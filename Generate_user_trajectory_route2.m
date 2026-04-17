clear;
close all;
clc

%% Convention for coordinate system used in wireless insite is ENU, so need to use the same for GPS satellite ephemeris

addpath("Functions\");
n_points = 6830;

% Sampling rate
imu_sampling_rate = 125;

% Intermittent points of the user trajectory
p1 = [437.2; 27.29; 0];

p2 = [305.68; -70.44; 0];

p3 = [279.81; -78.47; 0];

p4 = [227.43; -86.65; 0];

p5 = [114.8; -100.13; 0];

p6 = [4.87; -33.76; 0];

p7 = [-18.88; -8.6; 0];

% Start generating the routes
c_pts = floor(norm(p2-p1)/(10/imu_sampling_rate));
section1 = 10*1/imu_sampling_rate*((p2 - p1)/norm(p2-p1))*(0:1:c_pts) + p1;

% Turn from p2 to p3
theta = pi - acos((p1-p2)'*(p4-p3)/(norm(p1-p2)*norm(p4-p3)));

r = norm(p2 - p3)/(2*sin(theta/2));

c = circ_cent(p2, p3, r);
c = c(2, :)';
c = [c; 0];

angles = (0:0.0001:2*pi);
p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

min1 = 100;
min2 = 100;

idx1 = 0;
idx2 = 0;

for i = 1:length(angles)
    if norm(p(:, i) - p2) < min1
        idx1 = i;
        min1 = norm(p(:, i) - p2);
    end

    if norm(p(:, i) - p3) < min2
        idx2 = i;
        min2 = norm(p(:, i) - p3);
    end
end

angles = idx1*0.0001:4/r*1/imu_sampling_rate:idx2*0.0001;

p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

section2 = p;

% Straight pathways
c_pts = floor(norm(p4-p3)/(10/imu_sampling_rate));
section3 = 10*1/imu_sampling_rate*((p4 - p3)/norm(p4-p3))*(0:1:c_pts) + p3;

c_pts = floor(norm(p5-p4)/(10/imu_sampling_rate));
section4 = 10*1/imu_sampling_rate*((p5 - p4)/norm(p5-p4))*(0:1:c_pts) + p4;

% Turn from p5 to p6
theta = pi - acos((p4-p5)'*(p7-p6)/(norm(p4-p5)*norm(p7-p6)));

r = norm(p5 - p6)/(2*sin(theta/2));

c = circ_cent(p5, p6, r);
c = c(2, :)';
c = [c; 0];

angles = (0:0.0001:2*pi);
p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

min1 = 100;
min2 = 100;

idx1 = 0;
idx2 = 0;

for i = 1:length(angles)
    if norm(p(:, i) - p5) < min1
        idx1 = i;
        min1 = norm(p(:, i) - p5);
    end

    if norm(p(:, i) - p6) < min2
        idx2 = i;
        min2 = norm(p(:, i) - p6);
    end
end

angles = idx1*0.0001:4/r*1/imu_sampling_rate:idx2*0.0001;

p = r*[cos(angles); sin(angles); zeros(1, length(angles))] + c;

section5 = p;

c_pts = floor(norm(p7-p6)/(10/imu_sampling_rate));
section6 = 10*1/imu_sampling_rate*((p7 - p6)/norm(p7-p6))*(0:1:c_pts) + p6;


%% driving scenario

origin = [0 0 0];

% Radius of earth at the location
R_user = 6378000;

scenario = drivingScenario('GeoReference', origin, 'SampleTime', 1/imu_sampling_rate);
car = vehicle(scenario,'ClassID',1,'Length',4,'Width',2,'Height',1.2, 'Name', 'Car');

% trajectory
speed = [12 8 8*ones(1, length(section1) + length(section3) + length(section4) + length(section6) - 1500)];

roadWidth = 8;
roadCenters = [p1';
               section1(:, 1500)';
               section1(:, 1501:end)';
               section2';
               section3';
               section4';
               section5';
               section6'];
road(scenario,roadCenters,roadWidth);

N_samples = 8000;
true_position = zeros(N_samples, 3);
true_velocity = zeros(N_samples, 3);
true_angular_velocity = zeros(N_samples, 3);
true_acceleration = zeros(N_samples, 3);


%% Generate the trajectory

waypoints = roadCenters;
smoothTrajectory(car, waypoints, speed);
plot(scenario, 'Waypoints','off');

idx = 1; 
while advance(scenario)
    gTruth = state(car);
    true_position(idx, :) = gTruth.Position + [0, 0, 2]; % Height of vehicle
    true_velocity(idx, :) = gTruth.Velocity;
    true_angular_velocity(idx, :) = gTruth.AngularVelocity;
    true_acceleration(idx, :) = gTruth.Acceleration;
    idx = idx+1;
end

% user_traj = struct;
% user_traj.position = true_position(1:n_points, :);
% user_traj.velocity = true_velocity(1:n_points, :);
% save('User_Trajectories\Route2\User_Trajectory_route2_traj3.mat', "user_traj");