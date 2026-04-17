close all
clear all
clc

%% Compute the IMU measurements from user data

% imu_sampling_rate = 125;
% 
% velocity = user_traj.velocity;
% velocity = round(velocity, 5);
% 
% angular_velocity = zeros(size(velocity));
% acceleration = zeros(size(velocity));
% 
% for idx = 1:length(velocity)-1
%     angle = acos(velocity(idx+1, :)*velocity(idx, :)'/(norm(velocity(idx+1, :))*norm(velocity(idx, :))));
%     if angle < 2e-6
%         angular_velocity(idx, :) = [0, 0, 0];
%     else
%         disp(idx);
%         angular_velocity(idx, :) = imu_sampling_rate*angle*cross(velocity(idx, :), velocity(idx+1, :))/norm(cross(velocity(idx, :), velocity(idx+1, :)));
%     end
%     acceleration(idx, :) = imu_sampling_rate*(velocity(idx+1, :) - velocity(idx, :));
% end
% 
% acceleration(length(velocity), :) = acceleration(length(velocity)-1, :);
% angular_velocity(length(velocity), :) = angular_velocity(length(velocity)-1, :);
% 
% user_traj.angular_velocity = angular_velocity;
% user_traj.acceleration = acceleration;


%% Find correlation between different features from data

% clear all;
% close all;
% clc
% 
% gps_paths = load('Dataset\Route1\GPS_Channels_1_25_6751.mat');
% gps_paths = gps_paths.PATH_ORDERS;
% 
% leo_paths = load('Dataset\Route1\LEO_Channels_1_25_6751.mat');
% leo_paths = leo_paths.PATH_ORDERS;
% 
% user_traj = load('User_Trajectory_route1.mat');
% user_traj = user_traj.user_traj;
% 
% gps_data = zeros(271, 4, 5);
% leo_data = zeros(271, 5, 7);
% imu_data = zeros(271, 1, 6);
% 
% pseudorange_corr_output = zeros(271, 4, 1); % this is the correction in pseudoranges
% 
% % No. of IMU samples between 2 data samples
% N = 25;
% 
% 
% %% Constants
% 
% % acceleration of gravity
% g = 9.8;
% 
% % radius of earth
% R_earth = 6378e3;
% 
% % speed of light
% c = 3e8;
% 
% 
% %% GPS parameters
% 
% % Transmit power (Watts)
% Pt = 50;
% 
% % Noise parameters
% T = 300;
% 
% k = physconst("boltzmann");
% 
% BW = 2.4e6;
% 
% Noise = 10*log10(k*T*BW);
% 
% % Rx antennas gain (dB)
% rx_gain = 6;
% 
% 
% %% IMU sensors
% 
% % Sampling time (s)
% T_s = 1/125;
% 
% % Angle random walk (rad/sec/Hz^0.5)
% Root_PSD_gyro = 4.36e-5;
% 
% % Measurement variance of Gyroscope (Stan dev = Root_PSD * sqrt(sampling frequency))
% var_gyro = Root_PSD_gyro^2/T_s;
% R_gyro = var_gyro*eye(3);
% 
% % Initial gyroscope sensor bias (radians/sec)
% b_g_0 = 9.7e-5*[1; 1; 1];
% b_g_true = b_g_0;
% 
% % Bias noise covariance matrix (radians^2/sec^2)
% Q_g = 2.11e-12*eye(3);
% 
% % Velocity random walk (m/sec^2/Hz^0.5)
% Root_PSD_accl = 1e-3;
% 
% % Measurement variance of Accelerometer (Stan dev = Root_PSD * sqrt(sampling frequency))
% var_accl = Root_PSD_accl^2/T_s;
% R_accl = var_accl*eye(3);
% 
% % Initial accelerometer sensor bias (m/sec^2)
% b_a_0 = 4.9e-2*[1; 1; 1];
% b_a_true = b_a_0;
% 
% % Bias noise covariance matrix (m^2/sec^4)
% Q_a = 8.64e-8*eye(3);
% 
% 
% %% Start the loop
% 
% for idx = 1:271
%     %% GPS data    
%     best_sat = zeros(4, 1);
%     pathgain = -500*ones(4, 1);
%     for i_sat = 1:8
%         if max(cell2mat(gps_paths{idx}{i_sat}.Pathgain)) > min(pathgain)
%             [min_pathloss, min_sat_idx] = min(pathgain);
%             pathgain(min_sat_idx) = max(cell2mat(gps_paths{idx}{i_sat}.Pathgain));
%             best_sat(min_sat_idx) = i_sat;
%         end
%     end
%     best_sat = sort(best_sat);
% 
%     for i_sat = 1:length(best_sat)
%         [pathgain, best_path] = max(cell2mat(gps_paths{idx}{best_sat(i_sat)}.Pathgain));
%         gps_data(idx, i_sat, 1) = pathgain - Noise + 10*log10(Pt) + rx_gain + 10*log10(BW); % Carrier to Noise density is calculated instead of SNR which will be a large negative value
%         gps_data(idx, i_sat, 2) = cell2mat(gps_paths{idx}{best_sat(i_sat)}.Doppler(best_path));
%         gps_data(idx, i_sat, 3) = cell2mat(gps_paths{idx}{best_sat(i_sat)}.ToA(best_path))*c - 2e7;
% 
%         Inter_Locs = cell2mat(gps_paths{idx}{best_sat(i_sat)}.inter_locs(best_path));
%         r_sat = Inter_Locs(1, :);
%         r_user = Inter_Locs(end, :);
% 
%         dir = (r_sat - r_user)/norm(r_sat - r_user);
%         theta = acos(dir(3))*180/pi;
%         if dir(1) >= 0
%             phi = asin(dir(2)/sin(theta*pi/180))*180/pi;
% 
%         elseif dir(2) >= 0
%             phi = acos(dir(1)/sin(theta*pi/180))*180/pi;
% 
%         else
%             phi = -acos(dir(1)/sin(theta*pi/180))*180/pi;
%         end
%         phi = mod(phi, 360);
% 
%         gps_data(idx, i_sat, 4) = 90 - theta;
%         gps_data(idx, i_sat, 5) = phi;
% 
%         pseudorange_corr_output(idx, i_sat, 1) = cell2mat(gps_paths{idx}{best_sat(i_sat)}.ToA(best_path))*c - norm(r_sat - r_user);
%     end
% 
%     %% LEO data
%     sat_idx = cell2mat(leo_paths{idx}{1}.AOA_THETA) > 90; % exclude the paths reaching the Rx planar array from below
%     [pathgains, best_paths] = maxk(cell2mat(leo_paths{idx}{1}.Pathgain) - 500*sat_idx, 5);
%     leo_data(idx, :, 1) = (10.^(0.1*pathgains)/sum(10.^(0.1*pathgains)));
%     % temp = leo_data(idx, :, 1);
%     % temp(temp < -100) = -10;
%     % leo_data(idx, :, 1) = temp;
%     leo_data(idx, :, 2) = cell2mat(leo_paths{idx}{1}.Doppler(best_paths));
%     leo_data(idx, :, 3) = (cell2mat(leo_paths{idx}{1}.ToA(best_paths)) - min(cell2mat(leo_paths{idx}{1}.ToA(best_paths))))*c;
%     leo_data(idx, :, 4) = 90 - cell2mat(leo_paths{idx}{1}.AOA_THETA(best_paths));
%     temp = leo_data(idx, :, 4);
%     temp(temp < 0) = 0;
%     leo_data(idx, :, 4) = temp;
%     leo_data(idx, :, 5) = cell2mat(leo_paths{idx}{1}.AOA_PHI(best_paths));
% 
%     Inter_Locs = cell2mat(leo_paths{idx}{1}.inter_locs(best_paths(1)));
%     r_sat = Inter_Locs(1, :);
%     r_user = Inter_Locs(end, :);
% 
%     dir = (r_sat - r_user)/norm(r_sat - r_user);
%     theta = acos(dir(3))*180/pi;
%     if dir(1) >= 0
%         phi = asin(dir(2)/sin(theta*pi/180))*180/pi;
% 
%     elseif dir(2) >= 0
%         phi = acos(dir(1)/sin(theta*pi/180))*180/pi;
% 
%     else
%         phi = -acos(dir(1)/sin(theta*pi/180))*180/pi;
%     end
%     phi = mod(phi, 360);
% 
%     leo_data(idx, :, 6) = 90 - theta;
%     leo_data(idx, :, 7) = phi;
% 
%     %% IMU data
%     r_user = r_user + [0, 0, R_earth];
%     g_true = -g*r_user/norm(r_user);
% 
%     for n = 1:N
%         b_a_true = b_a_true + sqrt(Q_a)*normrnd(0, 1, [3,1]);
%         b_g_true = b_g_true + sqrt(Q_g)*normrnd(0, 1, [3,1]);
%     end
% 
%     imu_data(idx, 1, 1:3) = (user_traj.acceleration(25*(idx-1)+1, :) - g_true) + b_a_true' + (sqrt(R_accl)*normrnd(0, 1, [3,1]))';
%     imu_data(idx, 1, 4:6) = user_traj.angular_velocity(25*(idx-1)+1, :) + b_g_true' + (sqrt(R_gyro)*normrnd(0, 1, [3,1]))';
% end
% 
% 
% %% Compute the correlation between LEO and GPS features
% 
% mean_gps = zeros(4*3, 1);
% mean_leo = zeros(5*5, 1);
% % correlation = zeros(5*5, 4*3);
% 
% variance_leo = zeros(5*5, 5*5);
% variance_gps = zeros(4*3, 4*3);
% 
% for idx = 1:271
%     temp = reshape(gps_data(idx, :, 1:3), 4, 3);
%     mean_gps = mean_gps + 1/271*reshape(temp', 4*3, 1);
% 
%     temp = reshape(leo_data(idx, :, 1:5), 5, 5);
%     mean_leo = mean_leo + 1/271*reshape(temp', 5*5, 1);
% end
% 
% for idx = 1:271
%     temp_gps = reshape(gps_data(idx, :, 1:3), 4, 3);
%     variance_gps = variance_gps + 1/271*(reshape(temp_gps', 4*3, 1) - mean_gps)*(reshape(temp_gps', 4*3, 1) - mean_gps)';
% 
%     temp_leo = reshape(leo_data(idx, :, 1:5), 5, 5);
%     variance_leo = variance_leo + 1/271*(reshape(temp_leo', 5*5, 1) - mean_leo)*(reshape(temp_leo', 5*5, 1) - mean_leo)';
% 
%     % correlation = correlation + 1/271*(reshape(temp_leo', 5*5, 1) - mean_leo)*(reshape(temp_gps', 4*3, 1) - mean_gps)';
% end
% 
% % for i = 1:5*5
% %     for j = 1:4*3
% %         correlation(i, j) = correlation(i, j)/sqrt(variance_leo(i, i)*variance_gps(j, j));
% %     end
% % end
% 
% 
% %% Compute correlation between output and inputs
% 
% x_imu = zeros(270, 3);
% delta_x = zeros(270, 3);
% b_a_true = b_a_0;
% 
% for idx0 = 1:270
%     prev_x = user_traj.position(25*(idx0-1)+1, :);
%     prev_v = user_traj.velocity(25*(idx0-1)+1, :);
%     x = prev_x;
%     v = prev_v;
% 
%     for n = 1:N
%         b_a_true = b_a_true + sqrt(Q_a)*normrnd(0, 1, [3,1]);
%         acceleration = user_traj.acceleration(25*(idx0-1)+n, :) + b_a_true' + (sqrt(R_accl)*normrnd(0, 1, [3,1]))';
%         x = x + v*T_s + 1/2*acceleration*T_s^2;
%         v = v + acceleration*T_s;
%     end
%     x_imu(idx0, :) = x;
%     delta_x(idx0, :) = x - user_traj.position(25*(idx0)+1, :);
% end
% 
% mean_delta_x = mean(delta_x, 1);
% mean_x_imu = mean(x_imu, 1);
% variance_x_imu = var(x_imu);
% variance_delta_x = var(delta_x);
% 
% % correlation = zeros(3, 3);
% % 
% % for idx0 = 1:270
% %     correlation = correlation + 1/270*(x_imu(idx0, :) - mean_x_imu)'*(delta_x(idx0, :) - mean_delta_x);
% % end
% % 
% % for i = 1:3
% %     for j = 1:3
% %         correlation(i, j) = correlation(i, j)/(sqrt(variance_x_imu(i)*variance_delta_x(j)));
% %     end
% % end
% 
% correlation = zeros(5*5 + 4*3, 3);
% mean_features = [mean_gps; mean_leo];
% variance_features = [diag(variance_gps); diag(variance_leo)];
% 
% imu_data = reshape(imu_data, 271, 6);
% mean_imu_data = mean(imu_data, 1);
% variance_imu_data = var(imu_data);
% 
% for idx0 = 1:270
%     temp_gps = reshape(gps_data(idx0+1, :, 1:3), 4, 3);
%     temp_leo = reshape(leo_data(idx0+1, :, 1:5), 5, 5);
%     sat_features = [reshape(temp_gps', 4*3, 1); reshape(temp_leo', 5*5, 1)];
% 
%     correlation = correlation + 1/270*(sat_features - mean_features)*(delta_x(idx0, :) - mean_delta_x);
% end
% 
% for i = 1:4*3 + 5*5
%     for j = 1:3
%         correlation(i, j) = correlation(i, j)/(sqrt(variance_features(i)*variance_delta_x(j)));
%     end
% end


%% Compute correlation between AoAs of channel paths of GPS and LEO satellites which are close to each other (+-10 degrees)

% gps_paths = load('Ray_Tracing_Dataset\Route1\GPS_Channels_1_25_6776_traj1.mat');
% gps_paths = gps_paths.PATH_ORDERS;
% leo_paths = load('Ray_Tracing_Dataset\Route1\LEO_Channels_1_25_6776_traj1.mat');
% leo_paths = leo_paths.PATH_ORDERS;
% 
% leosat1 = load('Satellite_Trajectories\LEO_Satellite1_Trajectory.mat');
% leosat2 = load('Satellite_Trajectories\LEO_Satellite2_Trajectory.mat');
% leosat3 = load('Satellite_Trajectories\LEO_Satellite3_Trajectory.mat');
% leosat = [leosat1 leosat2 leosat3];
% gpssat = load('Satellite_Trajectories\GPS_Satellite_Trajectory.mat');
% gpssat = gpssat.gps_sat_traj;
% 
% n_gps = 8;
% n_leo = 3;
% n_paths = length(leo_paths);
% n_channel_paths = 4;
% 
% leo_paths_phi = zeros(n_paths, n_leo, n_channel_paths);
% leo_paths_theta = zeros(n_paths, n_leo, n_channel_paths);
% leo_paths_pathgain = zeros(n_paths, n_leo, n_channel_paths);
% leo_paths_dir = zeros(n_paths, n_leo, 2);
% 
% gps_paths_phi = zeros(n_paths, n_gps, n_channel_paths);
% gps_paths_theta = zeros(n_paths, n_gps, n_channel_paths);
% gps_paths_pathgain = zeros(n_paths, n_gps, n_channel_paths);
% gps_paths_dir = zeros(n_paths, n_gps, 2);
% 
% for i_paths = 1:n_paths
%     for i_leo = 1:n_leo
%         sat_idx = cell2mat(leo_paths{i_paths}{i_leo}.AOA_THETA) > 90; % exclude the paths reaching the Rx planar array from below
%         [pathgains, best_paths] = maxk(cell2mat(leo_paths{i_paths}{i_leo}.Pathgain) - 500*sat_idx, n_channel_paths);
% 
%         leo_paths_theta(i_paths, i_leo, :) = 90 - cell2mat(leo_paths{i_paths}{i_leo}.AOA_THETA(best_paths));
%         leo_paths_phi(i_paths, i_leo, :) = cell2mat(leo_paths{i_paths}{i_leo}.AOA_PHI(best_paths));
%         leo_paths_pathgain(i_paths, i_leo, :) = (10.^(0.1*pathgains)/sum(10.^(0.1*pathgains)));
% 
%         r_sat = reshape(leosat(i_leo).leo_sat_traj.position(25*(i_paths-1)+1, :), 1, 3);
%         dir = (r_sat)/norm(r_sat);
%         theta = acos(dir(3))*180/pi;
%         if dir(1) >= 0
%             phi = asin(dir(2)/sin(theta*pi/180))*180/pi;
% 
%         elseif dir(2) >= 0
%             phi = acos(dir(1)/sin(theta*pi/180))*180/pi;
% 
%         else
%             phi = -acos(dir(1)/sin(theta*pi/180))*180/pi;
%         end
%         phi = mod(phi, 360);
% 
%         leo_paths_dir(i_paths, i_leo, 1) = 90 - theta;
%         phi = double(int64(phi*1000))/1000;
%         phi = mod(phi, 360);
%         leo_paths_dir(i_paths, i_leo, 2) = phi;
%     end
% 
%     for i_gps = 1:n_gps
%         sat_idx = cell2mat(gps_paths{i_paths}{i_gps}.AOA_THETA) > 90; % exclude the paths reaching the Rx planar array from below
%         [pathgains, best_paths] = maxk(cell2mat(gps_paths{i_paths}{i_gps}.Pathgain) - 500*sat_idx, n_channel_paths);
% 
%         gps_paths_theta(i_paths, i_gps, :) = 90 - cell2mat(gps_paths{i_paths}{i_gps}.AOA_THETA(best_paths));
%         gps_paths_phi(i_paths, i_gps, :) = cell2mat(gps_paths{i_paths}{i_gps}.AOA_PHI(best_paths));
%         gps_paths_pathgain(i_paths, i_gps, :) = (10.^(0.1*pathgains)/sum(10.^(0.1*pathgains)));
% 
%         r_sat = reshape(gpssat.position(25*(i_paths-1)+1, i_gps, :), 1, 3);
% 
%         dir = r_sat/norm(r_sat);
%         theta = acos(dir(3))*180/pi;
%         if dir(1) >= 0
%             phi = asin(dir(2)/sin(theta*pi/180))*180/pi;
% 
%         elseif dir(2) >= 0
%             phi = acos(dir(1)/sin(theta*pi/180))*180/pi;
% 
%         else
%             phi = -acos(dir(1)/sin(theta*pi/180))*180/pi;
%         end
%         phi = mod(phi, 360);
% 
%         gps_paths_dir(i_paths, i_gps, 1) = 90 - theta;
%         gps_paths_dir(i_paths, i_gps, 2) = phi;
%     end
% end
