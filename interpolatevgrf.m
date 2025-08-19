clear; clc;
% Sample vGRF segment data (replace with your actual measurements)
vgrf_segment = [0.42, 108.63, 390.63, 514.88, 548.99, 477.32, 430.64, 418.61, ...
                  433.01, 434.58, 420.04, 415.76, 356.29, 154.05, -1.39];


% Interpolate the segment to 101 points (default)
interp_vgrf = interpolate_vgrf(vgrf_segment);

% Optional: plot to visualize the result
figure;
plot(linspace(0, 100, length(vgrf_segment)), vgrf_segment, 'o-', 'DisplayName', 'Original vGRF');
hold on;
plot(linspace(0, 100, length(interp_vgrf)), interp_vgrf, '-', 'DisplayName', 'Interpolated vGRF');
xlabel('% Stance Phase');
ylabel('vGRF');
legend show;
title('Interpolated Vertical GRF Segment');


function interp_vgrf = interpolate_vgrf(vgrf_segment, n_points)
    if nargin < 2
        n_points = 101;
    end
    original_length = length(vgrf_segment);
    original_x = linspace(0, 100, original_length);
    target_x = linspace(0, 100, n_points);
    
    interp_vgrf = interp1(original_x, vgrf_segment, target_x, 'pchip');  % Shape-preserving
end

