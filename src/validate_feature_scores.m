function [scores,dimensions] = validate_feature_scores(scores)
%VALIDATE_FEATURE_SCORES Require one finite real score vector per view.
    if ~iscell(scores) || ~isvector(scores) || isempty(scores)
        error('FedARMUFS:Scores','Scores must be a nonempty cell vector of views.');
    end
    scores = scores(:)'; dimensions = zeros(1,numel(scores));
    for v = 1:numel(scores)
        s = scores{v};
        if ~isnumeric(s) || ~isreal(s) || ~isvector(s) || isempty(s) || ...
                any(~isfinite(s(:)))
            error('FedARMUFS:Scores','View %d must contain a finite real score vector.',v);
        end
        scores{v} = double(s(:));
        dimensions(v) = numel(s);
    end
end
