clear;
close all;
clc;

user = 1%*Load locations you want here*;
user = user.user_traj;
% GPS antenna gain
gain = 15;

% Carrier frequency for GPS
f_c_gps = 1.57542e9;

% Carrier frequency for LEO
f_c_leo = 11.45e9;

% Speed of light
c = 299792458;

Phi1_1 = 135.6150;
Phi1_2 = Phi1_1 + 180;
Phi2_1 = 230.7016;
Phi2_2 = Phi2_1 - 180;
n_leo = 6;
sat_idx = zeros(680, n_leo);

for idx = 10*(0:1:680) + 1
    idx
    cd Wireless_Insite_folders\;
    folder_name = strcat('LEO_SatCom_channel', num2str(idx));
    copyfile('..\Boston_SatCom', folder_name);

    cd(folder_name);

    addpath("..\..\Functions\");

    params = struct;
    params.loc = user.position(idx, :);
    params.name = "UE";
    r_user = user.position(idx, :);

    update_center_location_mult_x3d(params);
    update_center_location_mult_txrx(params);


    %% LEO Satellites (Assumption point transmitters)
  

    params = struct;
    params.name = "BS";
    r_BS = reshape([0,0,20],1,3);
    params.loc = r_BS;
    update_center_location_mult_x3d(params);
    update_center_location_mult_txrx(params);

    cd ..
    cd ..

   
end