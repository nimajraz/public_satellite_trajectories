clear;
close all;
clc

%% Convention for coordinate system used in wireless insite is ENU, so need to use the same for GPS satellite ephemeris

addpath("Functions\");

p1 = [150; -320; 0];

p2 = [16.831100; -202.726700; 0];

p3 = [-91.24; -97.02; 0];

p4 = [-101.95; -99.24; 0];

p5 = [-230; -260; 0];

theta = pi - acos((p2-p3)'*(p5-p4)/(norm(p2-p3)*norm(p5-p4)));

r = norm(p3 - p4)/(2*sin(theta/2));

c = circ_cent(p3, p4, r);
c = c(1, :)';
c = [c; 0];

angles = (0:0.0001:2*pi);
p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

min1 = 100;
min2 = 100;

idx1 = 0;
idx2 = 0;

for i = 1:length(angles)
    if norm(p(:, i) - p3) < min1
        idx1 = i;
        min1 = norm(p(:, i) - p3);
    end

    if norm(p(:, i) - p4) < min2
        idx2 = i;
        min2 = norm(p(:, i) - p4);
    end
end

angles = idx1*0.0001:4/r*1/125:idx2*0.0001;

p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

section1 = 10*1/125*((p2 - p1)/norm(p2-p1))*(0:1:2218) + p1;

p2 = section1(:, end);
p3 = p(:, 1);
p4 = p(:, end);

section2 = 10*1/125*((p3-p2)/norm(p3-p2))*(1:1:1890) + p2;

section3 = p;

section4 = 10*1/125*((p5-p4)/norm(p5-p4))*(1:1:2570) + p4;


%% driving scenario

imu_sampling_rate = 125;

origin = [0 0 0];

% Radius of earth at the location
R_user = 6378000;

scenario = drivingScenario('GeoReference', origin, 'SampleTime', 1/imu_sampling_rate);
car = vehicle(scenario,'ClassID',1,'Length',4,'Width',2,'Height',1.2, 'Name', 'Car');

% Trajectory
speed = [17 17 17*ones(1, length(section1(:, 1801:end))) 17*ones(1, length(section2(:, 1:300))) 17 7 7*ones(1, length(section2(:, 1551:end))) 7*ones(1, length(section3)) 7*ones(1, length(section4(:, 1:300))) 7 7];

roadWidth = 8;
roadCenters = [p1';
               section1(:, 1800)';
               section1(:, 1801:end)';
               section2(:, 1:300)';
               section2(:, 301)';
               section2(:, 1550)';
               section2(:, 1551:end)';
               section3';
               section4(:, 1:300)';
               section4(:, 301)';
               section4(:, end)'];
road(scenario,roadCenters,roadWidth);

N_samples = 10000;
true_position = zeros(N_samples, 3);
true_velocity = zeros(N_samples, 3);

n_s = 6830;


%% GPS satellites (gnssMeasurementGenerator() uses only GPS constellation)

rng default
t0 = datetime(2024,6,24,17,5,33);
gps = gnssMeasurementGenerator(SampleRate=imu_sampling_rate, ...
                                ReferenceLocation=scenario.GeoReference, ...
                                MaskAngle=10, InitialTime=t0);
mountingLocation = [0 0 0];
addSensors(scenario, {gps}, car.ActorID, mountingLocation);

% Satellites with elevation angles less than mask angle would not be considered
mask_angle = 15;


%% Generate the trajectory

waypoints = roadCenters;
smoothTrajectory(car, waypoints, speed);
plot(scenario, 'Waypoints','off');

idx = 1; 
while advance(scenario)
    [~, satPos, ~] = gps();
    if idx == 1
        gps_prev_pos = zeros(size(satPos));
        satPos = satPos - repmat([R_user, 0, 0], length(satPos), 1);
        gps_prev_pos(:, 3) = satPos(:, 1);
        gps_prev_pos(:, 2) = satPos(:, 3);
        gps_prev_pos(:, 1) = satPos(:, 2);
        temp = satPos;
        gps_prev_pos = filter_mask_angles(gps_prev_pos, mask_angle);
        n_sat = length(gps_prev_pos);
        gps_positions = zeros(8000, n_sat, 3);
        gps_velocity = zeros(8000, n_sat, 3);
        idx = idx+1;
        continue;
    end
    gps_curr_pos = zeros(size(satPos));
    satPos = satPos - repmat([R_user, 0, 0], length(satPos), 1);
    gps_curr_pos(:, 3) = satPos(:, 1);
    gps_curr_pos(:, 2) = satPos(:, 3);
    gps_curr_pos(:, 1) = satPos(:, 2);
    gps_curr_pos = filter_mask_angles(gps_curr_pos, mask_angle);

    gps_positions(idx-1, :, :) = gps_curr_pos;
    gps_velocity(idx-1, :, :) = (gps_curr_pos - gps_prev_pos)*imu_sampling_rate;
    
    gTruth = state(car);
    true_position(idx-1, :) = gTruth.Position + [0, 0, 2]; % Height of vehicle
    true_velocity(idx-1, :) = gTruth.Velocity;
    idx = idx+1;
    gps_prev_pos = gps_curr_pos;
end

% user_traj = struct;
% user_traj.position = true_position(2:n_s+1, :);
% user_traj.velocity = true_velocity(2:n_s+1, :);
% save('User_Trajectories\Route1\User_Trajectory_route1_traj9.mat', "user_traj");
% 
% gps_sat_traj = struct;
% gps_sat_traj.position = gps_positions(2:n_s+1, :, :);
% gps_sat_traj.velocity = gps_velocity(2:n_s+1, :, :);
% save('Satellite_Trajectories\GPS_Satellite_Trajectory.mat', "gps_sat_traj");


%% Functions

function gps_pos = filter_mask_angles(gps_pos, mask_angle)
    
    i = 1;
    while i <= length(gps_pos)
        dir = gps_pos(i, :)/norm(gps_pos(i, :));
        theta = 90 - 180/pi*acos(dir(3));

        if theta <= mask_angle
            gps_pos(i, :) = [];
            continue;
        end
        i = i+1;
    end
end