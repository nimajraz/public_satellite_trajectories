## Citation Guidelines
If you plan to use this code or parts of it in your own research, please cite the following paper:
>N. Razavi, M. Bayraktar, N. González-Prelcic and R. W. Heath, "Interference-Aware Multiuser Hybrid Precoding for Coexistence with LEO Satellite Communication," MILCOM 2025 - 2025 IEEE Military Communications Conference (MILCOM), Los Angeles, CA, USA, 2025, pp. 344-349, doi: 10.1109/MILCOM64451.2025.11310055.

**BibTeX:**
```bibtex
@inproceedings{razavi2025interference,
  title={Interference-Aware Multiuser Hybrid Precoding for Coexistence with LEO Satellite Communication},
  author={Razavi, Nima and Bayraktar, Murat and Gonz{\'a}lez-Prelcic, Nuria and Heath, Robert W},
  booktitle={MILCOM 2025-2025 IEEE Military Communications Conference (MILCOM)},
  pages={344--349},
  year={2025},
  organization={IEEE}
}
```
Codes in this folder are used to automatically generate ray-tracing simulation results. 
### Generate the user and satellite trajectory
1. Run 
	a. 'Generate_user_and_GNSS_trajectory_route1.m' to generate GPS satellite trajectories and user trajectory for 'Route 1'. You can also set the time at which you require the trajectories of the GPS satellites.
	b. 'Generate_user_trajectory_route#.m' to generate user trajectories for routes 2 to 7
	c. 'Satellite_Trajectories\Generate_LEO_satellite_path.m' to generate the trajectories of LEO satellites 
	with time intervals = IMU Sampling rate
	
	NOTE: You can also use 'Satellite_Trajectories\TLE_files\Generate_Satellite_trajectory_TLE.py' to generate the GPS satellites' and LEO satellites' trajectories using TLE files saved from https://celestrak.org/NORAD/elements/

2. Run 'Satellite_Trajectories\Add_atmos_refraction_effects.m' to generate apparent positions for satellites as a consequence of atmospheric refractions


### Simulation process
1. Configure `.\Boston_SatCom\batch_file.bat` which specify the Wireless Insite directory

2. Run a single simulation instance using the GUI by setting up the satellite transmitters, user receiver, antenna parameters, waveform, etc. This will configure the setup file, .xml file, .txrx files, etc., for our setup. Later, we will only change the parameters related to the location of the transmitters and receiver using MATLAB scripts to generate the channels for the entire trajectories.

3. Run 'GeneratingFolderMult.m' to generate copies of original simulation folder 'Boston_SatCom' and update the .xml and .txrx files of the copied version based on the location of the receiver and transmitters. All the generated copies are saved in the folder 'Wireless_Insite_folders'

3. Run 'Wireless_Insite_folders\batchfile_RunAll.bat' to run wireless insite simulation and generate .txt files that contain channel parameters

   * .bat coding: [for loop using .bat](https://blog.csdn.net/Victor2code/article/details/103555832)

### Results & post processing
After the simulation, in every ".\LEO_SatCom_channel#" (".\GNSS_SatCom_channel#") there will be a folder "x3d", which includes all the `.p2m` files generated containing all the channel information. 

1. Then we just need to extract the channel information using the code 'process_to_datasets.m'
