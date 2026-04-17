%% Localization by solving a least squares problem of AoA from multiple LEO satellites

clear all;
close all;
clc

r_user = [0 0 0];
v_user = [10 0 0];

c = 3e8;
f_c = 11.45e9;

angle_std = 0.03;
doppler_var = 5e3;

r_sat = load("Satellite_Trajectories\TLE_files\Starlink_LEO_Satellite_Trajectory.mat");
leo_sat_traj = r_sat.leo_sat_traj;

i = 1:1;

r_sat = reshape(leo_sat_traj.position(10*(i-1)+1, 1, :), length(i), 3);
r_sat = [r_sat; reshape(leo_sat_traj.position(10*(i-1)+1, 2, :), length(i), 3)];
r_sat = [r_sat; reshape(leo_sat_traj.position(10*(i-1)+1, 3, :), length(i), 3)];
r_sat = [r_sat; reshape(leo_sat_traj.position(10*(i-1)+1, 4, :), length(i), 3)];
r_sat = [r_sat; reshape(leo_sat_traj.position(10*(i-1)+1, 5, :), length(i), 3)];

r_sat_err = r_sat + normrnd(0, 1e3, size(r_sat));

v_sat = reshape(leo_sat_traj.velocity(10*(i-1)+1, 1, :), length(i), 3);
v_sat = [v_sat; reshape(leo_sat_traj.velocity(10*(i-1)+1, 2, :), length(i), 3)];
v_sat = [v_sat; reshape(leo_sat_traj.velocity(10*(i-1)+1, 3, :), length(i), 3)];
v_sat = [v_sat; reshape(leo_sat_traj.velocity(10*(i-1)+1, 4, :), length(i), 3)];
v_sat = [v_sat; reshape(leo_sat_traj.velocity(10*(i-1)+1, 5, :), length(i), 3)];

true_dir = zeros(length(r_sat), 3);
dir = zeros(length(r_sat), 3);

true_doppler = zeros(length(r_sat), 1);
doppler = zeros(length(r_sat), 1);

N_loop = 1000;
err = zeros(1, N_loop);

for i_loop = 1:N_loop
    for k = 1:length(r_sat)
        true_dir(k, :) = (r_sat(k, :) - r_user)/norm(r_sat(k, :) - r_user);
        true_doppler(k, 1) = (r_sat(k, :) - r_user)*(v_user - v_sat(k, :))'/norm(r_sat(k, :) - r_user);
        
        theta = acos(true_dir(k, 3));
        phi = angle(true_dir(k, 1) + 1i*true_dir(k, 2));
    
        theta = theta + normrnd(0, pi/180*angle_std);
        phi = phi + normrnd(0, pi/180*angle_std);
    
        dir(k, :) = [sin(theta)*cos(phi), sin(theta)*sin(phi), cos(theta)];
        doppler(k, 1) = true_doppler(k, 1) + normrnd(0, sqrt(doppler_var*c^2/f_c^2));
    end
    
    r_u_0 = 1e4*[1 1 1];
    fun = @(r_u)([1e4*(dir - (r_sat_err - r_u)./repmat(vecnorm(r_sat_err - r_u, 2, 2), 1, 3)) [doppler(1) - (r_u - r_sat_err(1, :))*(v_sat(1, :)' - v_user')/norm(r_sat_err(1, :) - r_u); ...
                                                                                      doppler(2) - (r_u - r_sat_err(2, :))*(v_sat(2, :)' - v_user')/norm(r_sat_err(2, :) - r_u); ...
                                                                                      doppler(3) - (r_u - r_sat_err(3, :))*(v_sat(3, :)' - v_user')/norm(r_sat_err(3, :) - r_u); ...
                                                                                      doppler(4) - (r_u - r_sat_err(4, :))*(v_sat(4, :)' - v_user')/norm(r_sat_err(4, :) - r_u); ...
                                                                                      doppler(5) - (r_u - r_sat_err(5, :))*(v_sat(5, :)' - v_user')/norm(r_sat_err(5, :) - r_u)]]);
    options = optimoptions('lsqcurvefit', 'Algorithm', 'levenberg-marquardt', 'Display', 'off');
    r_u_pred = fsolve(fun, r_u_0, options);
    
    err(i_loop) = norm(r_user - r_u_pred);
end

histogram(err, 100);
xlabel("Position RMSE (metres)");