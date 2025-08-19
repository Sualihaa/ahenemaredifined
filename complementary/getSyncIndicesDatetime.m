function [start_indices, end_indices, rel_times] = getSyncIndicesDatetime(dt_timestamps)
    numCols = numel(dt_timestamps);

    % Find latest start and earliest end
    latestStart = max(cellfun(@(x) x(1), dt_timestamps));
    earliestEnd = min(cellfun(@(x) x(end), dt_timestamps));
    
    % Clip all signals to this common interval
    start_indices = zeros(1, numCols);
    end_indices = zeros(1, numCols);

    for i = 1:numCols
        t = dt_timestamps{i};
        start_indices(i) = find(t >= latestStart, 1, 'first');
        end_indices(i) = find(t <= earliestEnd, 1, 'last');
    end

    % Use the first sensor as time reference
    ref_time = dt_timestamps{1}(start_indices(1):end_indices(1));
    rel_times = seconds(ref_time - ref_time(1));
end
