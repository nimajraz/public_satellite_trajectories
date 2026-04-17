#import modules
import re
import xml.etree.ElementTree as ET
import os
import subprocess
import random
from copy import deepcopy
from pkg_resources import parse_version as pv

#START USER DEFINED SECTION
#filenames of the objects to be moved, the base study area settings to use for the created simulations and the setupfile of the project to be modified.
#if the script is placed outside of the project directory, the absolute path to the files should be specified.
objects = ["Hatchback A.object"]
studyArea = "Boston.Downtown with vehicles - 28 GHz.xml"
setup = "Boston.setup"

#These variables define if there will be moving Tx/Rx points along with the objects.  The Tx/Rx point will have the same motion as the object is is associated with.
#txRxMotion - Define if the script should move Tx/Rx poitns as well as objects.
#movingTxRxNames - The names of the Tx/Rx sets that will be moving.  The set will use the same motion as the associated object with the same position in the objects array defined above.
#If an object does not have a Tx/Rx point associated with it put False in the array ex: movingTxRxNames = ["Rx1", False]
txRxMotion = True
movingTxRxNames = ["Point 1"]

wibatchLocation = r"C:\Program Files\Remcom\Wireless InSite 3.3.5\bin\calc\wibatch.exe"
#licenseLocation is only required when running WI 3.3.4 or greater
licenseLocation = r"@ece-lic-11.ece.ncsu.edu"

#These variables define how the objects will move during the simulations. each variable should contain the same number of elements as the "objects variable" so that each object has it's own settings
#randomMovement - Define if the movement of the object will be random (True) or linear (False).
randomMovement = False

#Linear Movement Definitions
#direction - A 3 element array which provides a vector that the object will move along.  the elements are X,Y,Z
#distance - The distance the object will move, in meters, each simulation.  the actual movement distance will depend on the direction vector provided.
#instances - How many times the object will move.  each instance will create a simulation.  if all objects do not move for the same number of instances, objects wil remain stationary at their last position until all instances are simulated.
direction = [[0,1,0]]
distance = [20]
instances = [2]

#run the simulation for the initial position of the objects as well
runInitial = True

#END USER DEFINED SECTION
def filenameParts(filename):
    filepath = os.path.basename(filename)
    filenameSplit = filepath.split(".")
    return filenameSplit

def clearContents(files):
    for file in files:
        open(file, 'w+').close()

def getContent(file, lines=False):
    if lines == True:
        with open(file) as f:
            return f.readlines()
    else:
        with open(file) as f:
            return f.read()

def getStartingIndex(content, string):
    indexes = re.findall(string, content, re.DOTALL)
    return int(max(indexes)) + 1

def wiXmlString(tree):
    #convert the xml to a string to be parsed
    treeString = ET.tostring(tree, encoding='unicode', method='xml')
    #undo the modifications to the xml so that it is a valid WI study area again
    newTreeString = re.sub(r"SCRIPTPLACEHOLDER", r"remcom::rxapi::", treeString, flags=re.DOTALL)
    return newTreeString

def prepareTree(studyArea):
    tree = ET.fromstring(studyArea)
    #change the output location by adding an index to the directory
    for elementOutputLocation in tree.find("SCRIPTPLACEHOLDERJob/OutputLocation"):
        initialOutputLocation = elementOutputLocation.get("Value")
    #add index to the output prefix to identify files
    for elementOutputPrefix in tree.find("SCRIPTPLACEHOLDERJob/OutputPrefix"):    
        elementOutputPrefix.set("Value", newSetupFilename)
    #add index to the sqlite database to identify it
    for elementDatabaseLocation in tree.find("SCRIPTPLACEHOLDERJob/PathResultsDatabase/SCRIPTPLACEHOLDERPathResultsDatabase/Filename/SCRIPTPLACEHOLDERFileDescription/Filename"):
        elementDatabaseLocation.set("Value", f"./{initialOutputLocation}/{elementOutputPrefix.get('Value')}.{elementOutputLocation.get('Value')}.sqlite")
    return tree

def newCoord(coord, direction, moveFactor):
    if len(coord) == 3 and type(coord) == list:
        x = float(coord[0]) + direction[0]*moveFactor
        y = float(coord[1]) + direction[1]*moveFactor
        z = float(coord[2]) + direction[2]*moveFactor
        return [x,y,z]
    else:
        return float(coord) + direction*moveFactor

def generateTxRxBlock(txRxMatch, txRxType, position):
    txRxMatch = re.sub(fr"(begin_<\w+> {movingTxRxNames[objectIndex]})", r"\g<0> Position " + str(position+2), txRxMatch)
    txRxMatch = re.sub(r"(project_id.)(\d*)", fr"project_id {txRxIndex}", txRxMatch)
    #reposition the transmitter in the project so that it matches the simulation location
    if txRxType == "PointsOnFace":
        findString = r"begin_<face> \nMaterial \d+\nnVertices (\d+)"
    else:
        findString = r"nVertices (\d+)"
    numPoints = re.search(findString, txRxMatch)
    vertList = re.search(fr"{findString}(\n.*){{{numPoints.group(1)}}}", txRxMatch)
    verts = vertList.group(0).split("\n")
    #compute the new vertex locations, then convert each value to a string, then convert each line to a single string.
    verts[1:] = [" ".join(map(str,newCoord(vert.split(" "), direction[objectIndex], moveFactor))) for vert in verts[1:]]
    #convert the array to a string that will be appended to the end of the txrx file
    vertString = "\n".join(verts)
    txRxMatch = re.sub(fr"{findString}(\n.*){{{numPoints.group(1)}}}", vertString, txRxMatch)
    return txRxMatch

def updateTxRxXML(tree, name, direction, moveFactor, position):
    for element in tree.findall(".//TxRxSet"):
        xmlName = element.find(".//SCRIPTPLACEHOLDERString")
        if xmlName.get("Value") == name:
            for X in element.findall(".//X/SCRIPTPLACEHOLDERDouble"):
                X.set("Value", str(newCoord(X.get("Value"), direction[0], moveFactor)))
            for Y in element.findall(".//Y/SCRIPTPLACEHOLDERDouble"):
                Y.set("Value", str(newCoord(Y.get("Value"), direction[1], moveFactor)))
            for Z in element.findall(".//Z/SCRIPTPLACEHOLDERDouble"):
                Z.set("Value", str(newCoord(Z.get("Value"), direction[2], moveFactor)))
            for ID in element.findall(".//OutputID/SCRIPTPLACEHOLDERInteger"):
                ID.set("Value", str(txRxIndex))
            for description in element.findall(".//ShortDescription/SCRIPTPLACEHOLDERString"):
                description.set("Value", f"{description.get('Value')} Position {position+2}")
    return tree

def runSim(inputPath, outDir, lic, wibatchLocation, licenseLocation = ""):
    wibatch = os.path.basename(wibatchLocation)
    cmdFileInput = f' -f "{inputPath}"'
    cmdFileOutput = f' -out "{outDir}"'
    commandLine = f"{wibatch}{cmdFileInput}{cmdFileOutput}"
    if lic:
        commandLine = f"{commandLine} -set_licenses {licenseLocation}"
    print(f"Simulation execution command:  {commandLine}")
    #subprocess.run(commandLine, executable=wibatchLocation)

#check to make sure all user settings have the same number of elements
numberObjects = []
numberObjects.append(len(objects))
numberObjects.append(len(direction))
numberObjects.append(len(distance))
numberObjects.append(len(instances))
numberObjects.append(len(movingTxRxNames))
if (numberObjects.count(numberObjects[0]) != len(numberObjects)):
    print("User settings not defined for each moving object. Exiting")
    exit()

#complie some regex used for parsing the files
objectPlacementRegex = re.compile(r"(end_<feature>)\n(begin_<txrx_sets>)", re.DOTALL)
studyAreaPlacementRegex = re.compile(r"(end_<studyarea>)\n(begin_<feature>)")

studyAreaFilenameParts = filenameParts(studyArea)

setupFilenameParts = filenameParts(setup)
newSetupFile = f"{setupFilenameParts[0]}_movingobject.{setupFilenameParts[1]}"

newSetupFilename = newSetupFile.split(".")[0]

txRxFile = f"{setupFilenameParts[0]}.txrx"
newTxRxFile = f"{setupFilenameParts[0]}_movingobject.txrx"

#clear the contents of existing files created by the script
clearContents([newSetupFile,newTxRxFile])

#open files for reading
objectFilenameParts = []
objectContent = []
for item in objects:
    #finish parsing the filenames
    objectFilenameParts.append(filenameParts(item))
    objectContent.append(getContent(item, True))

setupContent = getContent(setup)
featureIndex = getStartingIndex(setupContent, r"feature (\d*)")
studyAreaIndex = getStartingIndex(setupContent, r"FirstAvailableStudyAreaNumber (\d*)") - 1

txRxContent = getContent(txRxFile)
txRxIndex = getStartingIndex(txRxContent, r"project_id (\d*)")

studyAreaContent = open(studyArea)
#use a regex on the xml so that it is suitable for parsing using ETree
editedStudyArea = ''    
for line in studyAreaContent:
    editedStudyArea += re.sub(r"remcom::rxapi::", "SCRIPTPLACEHOLDER", line, flags=re.MULTILINE | re.DOTALL)

#create a copy of the original position and modify it so we can view the results in the new setup file
tree = prepareTree(editedStudyArea)
#undo the modifications to the xml so that it is a valid WI study area again
editedTreeString = wiXmlString(tree)
newStudyAreaPath = f"{newSetupFilename}.{studyAreaFilenameParts[1]}.{studyAreaFilenameParts[2]}"
initialStudyAreaPath = newStudyAreaPath
newStudyArea = open(newStudyAreaPath, "w")
newStudyArea.write(editedTreeString)
newStudyArea.close()

#check the version of the software to see if we need to specify the license on the command line when running a simulation
#version 3.3.4 is the first version of WI to require this
baseVersion = "3.3.4.0"
version = re.search(r'(version=\")(.{7})(\")',editedStudyArea)
version = "3.4.4"
licenseRequired = pv(version[2]) >= pv(baseVersion)

#create the individual studyareas each with their own copy of the object and add them to the .setup file
for position in range(0,max(instances)):
    print(f"Generating run {position+1} of {max(instances)}")
    #Load the XML data to modify for this simulation
    tree = prepareTree(editedStudyArea)
    for objectIndex, item in enumerate(objects):
        print(f"Moving {objects[objectIndex]} and {movingTxRxNames[objectIndex]}")
        #modify object file to apply offset
        newObjectContent = deepcopy(objectContent[objectIndex])
        for lineIndex, line in enumerate(newObjectContent):
            #find the object name and and increment the index at the end
            newObjectContent[lineIndex] = re.sub(r"begin_<object>.+", r"\g<0> Position " + str(position+2), line)
            moveFactor = distance[objectIndex]*(position+1)
            if(position >= instances[objectIndex]):
                moveFactor = distance[objectIndex]*instances[objectIndex]
            #find the verticies of the object and perform the transformation
            if re.match(r'^-?\d*\.?\d*\s-?\d*\.?\d*\s-?\d*\.?\d*', line):
                xCoordinate, yCoordinate, zCoordinate = line.split(" ")
                newCoords = newCoord([xCoordinate, yCoordinate, zCoordinate], direction[objectIndex], moveFactor)
                newObjectContent[lineIndex] = f"{' '.join(map(str, newCoords))}\n"
        newObjectContentString = "".join(newObjectContent)
        #save the new object to a new file
        newObjectFilename = f"{objectFilenameParts[objectIndex][0]} Position {position+2}.{objectFilenameParts[objectIndex][1]}"
        outObject = open(newObjectFilename,'w')
        outObject.write(newObjectContentString)
        outObject.close()

        #replace the object with the transformed object    
        for element in tree.findall(".//Filename/SCRIPTPLACEHOLDERString"):
            if element.get("Value") == f"./{objectFilenameParts[objectIndex][0]}.{objectFilenameParts[objectIndex][1]}":
                element.set("Value", f"./{newObjectFilename}")
        
        #modify TxRx locations for user-defined set if Tx/Rx Movement is requested.
        if txRxMotion == True:
            if movingTxRxNames[objectIndex] != False:
                #add new Rx set to txrx file
                for match in re.finditer(r"begin_<(\w+)>.*?end_<\1>", txRxContent, re.DOTALL):
                    if match:
                        txRxBlock = match.group(0)
                        txRxType = match.group(1)
                        #check if it is the feature block we want by the feature name
                        if re.search(f"{movingTxRxNames[objectIndex]}$", txRxBlock, re.MULTILINE):
                            #duplicate feature and increment index
                            txRxBlock = generateTxRxBlock(txRxBlock, txRxType, position)
                            #update the xml with the new TxRx as well
                            tree = updateTxRxXML(tree, movingTxRxNames[objectIndex], direction[objectIndex], moveFactor, position)
                            txRxContent = f"{txRxContent}\n{txRxBlock}"
                            txRxIndex+=1
                        outTxRx = open(newTxRxFile,'w')
                        outTxRx.writelines(txRxContent)
                        outTxRx.close()

                        #replace .txrx in setup file with the new one
                        setupContent = re.sub(fr"filename ./{re.escape(txRxFile)}", fr"filename ./{newTxRxFile}", setupContent)

        #modify .setup to add the new study area to the project
        #update the study area indicies the time we modify the setup file in a loop.
        if objectIndex == 0:
            #duplicate existing study area and increment index
            setupContent = re.sub(r"FirstAvailableStudyAreaNumber.+", fr"FirstAvailableStudyAreaNumber {studyAreaIndex+1}", setupContent)
            match = re.search(r"begin_<studyarea>.*?end_<studyarea>", setupContent, re.DOTALL)
            studyAreaMatch = "\n"+match.group(0)+"\n"
            studyAreaMatch = re.sub(r"(begin_<studyarea>.+)", r"\g<0> Position " + str(position+2), studyAreaMatch)
            studyAreaMatch = re.sub(r"(StudyAreaNumber\s)(\d+)", fr"StudyAreaNumber {studyAreaIndex}", studyAreaMatch)
            #insert new study area after the last one in the file
            for studyAreaPlacementBounds in studyAreaPlacementRegex.finditer(setupContent):
                studyAreaMatchTop, studyAreaMatchBottom = studyAreaPlacementBounds.groups()
            setupContent = studyAreaPlacementRegex.sub(f"{studyAreaMatchTop}{studyAreaMatch}{studyAreaMatchBottom}", setupContent)

        #add new moving object to the setup file
        #find all feature blocks
        for match in re.finditer(r"begin_<feature>.*?end_<feature>", setupContent, re.DOTALL):
            if match:
                featureBlock = match.group(0)
                #check if it is the feature block we want by the feature name
                if re.search(f"{objectFilenameParts[objectIndex][0]}.{objectFilenameParts[objectIndex][1]}", featureBlock):
                    #duplicate feature and increment index
                    objectMatch =f"\n{match.group(0)}\n"
                    objectMatch = re.sub(r"filename.+", f"filename ./{newObjectFilename}", objectMatch)
                    objectMatch = re.sub(r"(feature\s)(\d+)", f"feature {featureIndex}", objectMatch)
                    featureIndex += 1
                    for objectPlacementBounds in objectPlacementRegex.finditer(setupContent):
                        objectMatchTop,objectMatchBottom = objectPlacementBounds.groups()
        #insert new object after the last one                
        setupContent = objectPlacementRegex.sub(f"{objectMatchTop}{objectMatch}{objectMatchBottom}", setupContent)

    editedTreestring = wiXmlString(tree)

    #save the new study area to a new file
    newStudyAreaPath = f"{newSetupFilename}.{studyAreaFilenameParts[1]} Position {position+2}.{studyAreaFilenameParts[2]}"
    newStudyArea = open(newStudyAreaPath, "w")
    newStudyArea.write(editedTreestring)
    newStudyArea.close()

    #delete any existing cache files to prevent them from being used.
    projectFiles = os.listdir(os.path.dirname(os.path.abspath(setup)))
    for file in projectFiles:
        if file.endswith(".cache"):
            os.remove(file)

    if runInitial == True:
        if position == 0:
            print("Running initial position simulation")
            runSim(initialStudyAreaPath, studyAreaFilenameParts[1], licenseRequired, wibatchLocation, licenseLocation)

    runSim(newStudyArea.name, f"{studyAreaFilenameParts[1]} Position {position+2}", licenseRequired, wibatchLocation, licenseLocation)

    studyAreaIndex += 1

#write out the modified setup file
outSetup = open(newSetupFile,'w')
outSetup.writelines(setupContent)
outSetup.close()
print(f"Created new setup file {newSetupFile}")
