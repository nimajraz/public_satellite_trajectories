paths = PATH_ORDERS{1}{1};

N_x_u = 24;
N_y_u = 24;

scs = 15e3;

toa = cell2mat(paths.ToA);
pathgain = cell2mat(paths.Pathgain);
pathgain = 10*log10(10.^(0.1*pathgain)/sum(10.^(0.1*pathgain)));
pathgain = 10.^(0.1*pathgain);
theta = cell2mat(paths.AOA_THETA);
phi = cell2mat(paths.AOA_PHI);
doppler = cell2mat(paths.Doppler);

theta = theta(theta <= 90);
pathgain = pathgain(theta <= 90);
toa = toa(theta <= 90);
phi = phi(theta <= 90);
doppler = doppler(theta <= 90);

H = zeros(N_y_u*N_x_u, 2);

APS = zeros(90, 360, 2);

for i = 1:length(theta)
    H(:, 1) = H(:, 1) + pathgain(i)*exp(1j*2*pi*0*doppler(i))*array_response_angle(1/2, 1/2, N_x_u, N_y_u, pi/180*phi(i), pi/180*theta(i));
    
    H(:, 2) = H(:, 2) + pathgain(i)*exp(1j*2*pi*1/scs*doppler(i))*array_response_angle(1/2, 1/2, N_x_u, N_y_u, pi/180*phi(i), pi/180*theta(i));
end

for ele = 0:90-1
    for azi = 0:360-1
        
        w = array_response_angle(1/2, 1/2, N_x_u, N_y_u, azi*pi/180, ele*pi/180);
        APS(ele+1, azi+1, :) = abs(w'*H);
    end
end

APS(:, :, 1) = APS(:, :, 1)/max(APS(:, :, 1), [], 'all');
APS(:, :, 2) = APS(:, :, 2)/max(APS(:, :, 2), [], 'all');
APS = 10.*log10(APS);

figure(1);
h1 = heatmap(APS(:, :, 1));
h1.XDisplayLabels = NaN*ones(360, 1);
h1.YDisplayLabels = NaN*ones(90, 1);
grid off;

figure(2);
h2 = heatmap(APS(:, :, 2));
h2.XDisplayLabels = NaN*ones(360, 1);
h2.YDisplayLabels = NaN*ones(90, 1);
grid off;


%% function
function arr = array_response_angle(d_x, d_y, N_x, N_y, phi, theta)
    
    a_x = 1/sqrt(N_x)*exp(-1i*2*pi*d_x*sin(theta)*cos(phi)*(0:N_x-1)).';
    a_y = 1/sqrt(N_y)*exp(-1i*2*pi*d_y*sin(theta)*sin(phi)*(0:N_y-1)).';

    arr = kron(a_y, a_x);
end