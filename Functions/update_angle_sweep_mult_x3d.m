function update_angle_sweep_mult_x3d(params)

    filename = 'Boston.Channel generation SatCom.xml';
    fileID = fopen(filename,'r');contents = fileread(filename);fclose(fileID);

    accuracy = 16;
    format=strcat('%.',num2str(accuracy),'f');

    org_str = extractBetween(contents,'<RaySpacing>','</RaySpacing>','Boundaries','inclusive');
    org_value = extractBetween(org_str,'"','"');
    new_value = cellstr(num2str(params.rayspacing, format));
    new_str = strrep(org_str, org_value, new_value);
    contents = cell2mat(strrep(contents, org_str, new_str));

    org_str = extractBetween(contents,'<StartPhi>','</StartPhi>','Boundaries','inclusive');
    org_value = extractBetween(org_str,'"','"');
    new_value = cellstr(num2str(params.startphi, format));
    new_str = strrep(org_str, org_value, new_value);
    contents = cell2mat(strrep(contents, org_str, new_str));

    org_str = extractBetween(contents,'<StartTheta>','</StartTheta>','Boundaries','inclusive');
    org_value = extractBetween(org_str,'"','"');
    new_value = cellstr(num2str(params.starttheta, format));
    new_str = strrep(org_str, org_value, new_value);
    contents = cell2mat(strrep(contents, org_str, new_str));

    org_str = extractBetween(contents,'<StopPhi>','</StopPhi>','Boundaries','inclusive');
    org_value = extractBetween(org_str,'"','"');
    new_value = cellstr(num2str(params.stopphi, format));
    new_str = strrep(org_str, org_value, new_value);
    contents = cell2mat(strrep(contents, org_str, new_str));

    org_str = extractBetween(contents,'<StopTheta>','</StopTheta>','Boundaries','inclusive');
    org_value = extractBetween(org_str,'"','"');
    new_value = cellstr(num2str(params.stoptheta, format));
    new_str = strrep(org_str, org_value, new_value);
    contents = cell2mat(strrep(contents, org_str, new_str));

    fileID = fopen(filename,'w');fprintf(fileID,'%s',contents);fclose(fileID);
end