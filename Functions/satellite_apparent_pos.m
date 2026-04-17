function r_sat_refr = satellite_apparent_pos(r_sat, r_u)

    % Radius of earth
    R_user = 6.378e6;
    
    d = norm(r_sat - r_u);
    dir = (r_sat - r_u)/norm(r_sat - r_u);
    
    theta_aoa = acos(dir(3))*180/pi;
    
    if dir(1) >= 0
        phi_aoa = asin(dir(2)/sin(theta_aoa*pi/180))*180/pi;
    
    elseif dir(2) >= 0
        phi_aoa = acos(dir(1)/sin(theta_aoa*pi/180))*180/pi;
    
    else
        phi_aoa = -acos(dir(1)/sin(theta_aoa*pi/180))*180/pi;
    end
    
    ele = 90 - acos(dir(3))*180/pi;
    
    
%% Parameters for tropospheric refraction
    
    % Pressure at observation point(hPa)
    P = 1013.25;
    
    % Temperature at observation point(Celsius)
    T = 15;
    
    % Relative Humidity(%)
    H = 100;
    
    % parameter a(m/%) and b(1/Celsius) for coastal areas
    a = 5.5e-4;
    b = 2.91e-2;
    
    % Average refractivity at Earth's surface
    N_s = 315;
    
    % Apparent elevation angle
    theta_refr = 90 - (ele + tau(r_u(3)*1e-3, ele));
    
    delta_L_v = 0.00227*P + a*10^(b*T)*H;
    
    h_0 = 1e6*delta_L_v/N_s;
    
    % Height of vehicle above sea level(m)
    h = r_u(3);
    
    k = 1 - ((1 + N_s*1e-6*exp(-h/h_0))*(R_user + h)/((1 + N_s*1e-6*exp(-1))*(R_user + h_0)))^2;
    
    % Change in apparent signal path length
    delta_L = delta_L_v/(sin(pi/180*ele)*sqrt(1 + k*cot(pi/180*ele)^2));
    
    % Apparent position of satellite
    r_sat_refr = (d + delta_L)*[sin(pi/180*theta_refr)*cos(pi/180*phi_aoa); sin(pi/180*theta_refr)*sin(pi/180*phi_aoa); cos(pi/180*theta_refr)] + r_u;
end


%% Functions

% Function to calculate the difference between apparent and true elevation
function t = tau(h, theta_0)
    
    t = 1/(1.728 + 0.5411*theta_0 + 0.03723*theta_0^2 + h*(0.1815 + 0.06272*theta_0 + 0.0138*theta_0^2) + h^2*(0.01727 + 0.008288*theta_0));
end