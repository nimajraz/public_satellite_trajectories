load('*PROCESSED DATASET LOCATIONS*', 'nonEmptyPATHS');
PATH_ORDERS_sat = nonEmptyPATHS;  % Save satellite data separately
load('C:\\Users\\nrazavi\\OneDrive - UC San Diego\\Desktop\\UE_ok\\Ray_Tracing_Boston\\UE_Data\\UE.mat', 'nonEmptyPATHS');
PATH_ORDERS_UE = nonEmptyPATHS;   % Save UE data separately

[~,total_Sats] = size(PATH_ORDERS_sat);
inds_of_Sat = randperm(total_Sats);
h_i = zeros(8, 1);
dists = zeros(N_sat,1);
for i = 1:N_sat
    currentData = PATH_ORDERS_sat{1,inds_of_Sat(i)}{1,1};
    h_temp = zeros(8,1);
    dists(i) = currentData.Distance;
    [~,actual_paths] = size(currentData.Pathgain);
    for p=1:actual_paths
        gain_dBm = currentData.Pathgain{p};
        theta_deg = currentData.AOA_THETA{p};
        phi_deg   = currentData.AOA_PHI{p};
        theta = double(theta_deg) * pi/180;
        phi   = double(phi_deg)   * pi/180;
        a_tx_y = exp(1j*pi*(0:N_tx_y-1)'*sin(theta)*cos(phi));
        a_tx_z = exp(1j*pi*(0:N_tx_z-1)'*sin(theta)*sin(phi));
        steering = kron(a_tx_y, a_tx_z);
        amplitude = 1;
        h_temp = h_temp + amplitude * steering;
    end
    h_i(:, i) = h_temp;
end
sums_of_hi = zeros(N_tx, N_tx);
for i = 1:N_sat
    sums_of_hi = sums_of_hi + h_i(:, i) * h_i(:, i)';
end


