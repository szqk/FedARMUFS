function [X, dimensions, num_samples] = validate_multiview(X)
%VALIDATE_MULTIVIEW Require finite, fully observed samples-by-features views.
    if ~iscell(X) || isempty(X) || ~isvector(X)
        error('FedARMUFS:Data', 'X must be a nonempty cell vector of views.');
    end
    X = X(:)';
    dimensions = zeros(1,numel(X));
    num_samples = size(X{1},1);
    if num_samples < 2
        error('FedARMUFS:Data', 'At least two local samples are required.');
    end
    for v = 1:numel(X)
        a = X{v};
        if ~isnumeric(a) || ~isreal(a) || ~ismatrix(a) || isempty(a) || ...
                size(a,1) ~= num_samples || any(~isfinite(a(:)))
            error('FedARMUFS:Data', ...
                'View %d must be a finite, real samples-by-features matrix with %d rows.', ...
                v,num_samples);
        end
        X{v} = double(a);
        dimensions(v) = size(a,2);
    end
end
