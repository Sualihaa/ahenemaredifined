function [start_indices, end_indices, times] = getSyncIndices(dt_timestamps)
    % Get the number of columns (sensors)
    numCols = size(dt_timestamps, 2);
    
    %find column with max start time
    t_min = 0;
    for col = 1:numCols
        
        temp_min = min(double(string(dt_timestamps{col})));
        
        if temp_min>t_min
            t_min = temp_min;
            strt_col = col;
        end
    end
    
    
    % Initialize the common elements set with the elements of the first column
    %commonElements = double(string(dt_timestamps{1}));
    commonElements = double(string(dt_timestamps{strt_col}));
    
    %tolerance = 0.008;
    tolerance = 0.005;
    
    % Intersect with elements of the remaining columns
    for col = 1:numCols
        commonElements = intersectWithTolerance(commonElements, double(string(dt_timestamps{col})),tolerance);
    end
    
    % If there are common elements, return the first one that appears in the original matrix order
    if ~isempty(commonElements)
        % Flatten the matrix to search in original order
        db_dt_timestamps = cellfun(@(x) double(string(x)),dt_timestamps,'UniformOutput',false);
        matrix_flat = vertcat(db_dt_timestamps{:});
        for i = 1:length(matrix_flat)
            if ismember(matrix_flat(i), commonElements) && matrix_flat(i) == commonElements(1)
                firstcommonElement = matrix_flat(i);
                
            elseif ismember(matrix_flat(i), commonElements) && matrix_flat(i) == commonElements(end)
                lastcommonElement = matrix_flat(i);
                break;
            end
        end
        
        % Find the index of the first common element in each column
        start_indices = zeros(1, numCols);
        for col = 1:numCols
            start_indices(col) = find(abs(db_dt_timestamps{col} - firstcommonElement) <= tolerance, 1);
        end
        
        % Find the index of the last common element in each column
        end_indices = zeros(1, numCols);
        for col = 1:numCols
            end_indices(col) = find(abs(db_dt_timestamps{col} - lastcommonElement) <= tolerance, 1);
        end
        
        %Select the sync timepoints
        times = db_dt_timestamps{1}(start_indices(1):end_indices(1));
        times = times - firstcommonElement;
        
    else
        % If no common element is found, return empty
        firstcommonElement = [];
        start_indices = [];
        end_indices = [];
        times = [];
    end
end

function result = intersectWithTolerance(a, b, tol)
    % Helper function to perform set intersection with tolerance
    result = [];
    for i = 1:length(a)
        if any(abs(b - a(i)) <= tol)
            result = [result; a(i)];
        end
    end
    result = unique(result,'stable');
end