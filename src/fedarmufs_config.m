function config = fedarmufs_config(feature_dimensions, num_clients, options)
%FEDARMUFS_CONFIG Public settings for one fixed-cohort aggregation round.
%   See README for the mapping from option names to manuscript symbols.
%   No input to this function should be selected using private client data.
%   Learning fields configure the bundled AFRC local learner and may also be
%   read by custom scorers. Protection uses clipping/noise/retention settings.

    if nargin < 3, options = struct(); end
    if ~isstruct(options) || ~isscalar(options)
        error('FedARMUFS:Options', 'options must be a scalar structure.');
    end
    validateattributes(feature_dimensions, {'numeric'}, ...
        {'real','finite','vector','integer','positive','nonempty'});
    validateattributes(num_clients, {'numeric'}, ...
        {'real','finite','scalar','integer','>=',2});
    defaults = struct('anchor_ratio',0.04, 'lambda',1, 'gamma',1, ...
        'max_iter',100, 'tol',0.01, 'zeta',0.9, ...
        'feature_selection_ratio',0.40, 'clip_norm',1, ...
        'epsilon',1, 'delta',1e-5, 'dp_enabled',true, ...
        'standardize_features',false);
    unknown = setdiff(fieldnames(options), fieldnames(defaults));
    if ~isempty(unknown)
        error('FedARMUFS:Options', 'Unknown option: %s.', unknown{1});
    end
    names = fieldnames(defaults);
    for j = 1:numel(names)
        if ~isfield(options,names{j})
            options.(names{j}) = defaults.(names{j});
        end
    end
    validateattributes(options.anchor_ratio, {'numeric'}, ...
        {'real','finite','scalar','>',0,'<=',1});
    positive = {'lambda','gamma','tol','clip_norm'};
    for j = 1:numel(positive)
        validateattributes(options.(positive{j}), {'numeric'}, ...
            {'real','finite','scalar','positive'}, mfilename, positive{j});
    end
    validateattributes(options.max_iter, {'numeric'}, ...
        {'real','finite','scalar','integer','positive'});
    validateattributes(options.zeta, {'numeric'}, ...
        {'real','finite','scalar','>',0,'<',1});
    validateattributes(options.epsilon, {'numeric'}, ...
        {'real','finite','scalar','>',0,'<=',1});
    validateattributes(options.delta, {'numeric'}, ...
        {'real','finite','scalar','>',0,'<',1});
    if ~islogical(options.dp_enabled) || ~isscalar(options.dp_enabled)
        error('FedARMUFS:Options', 'dp_enabled must be true or false.');
    end
    if ~islogical(options.standardize_features) || ~isscalar(options.standardize_features)
        error('FedARMUFS:Options', 'standardize_features must be true or false.');
    end
    dimensions = double(feature_dimensions(:)');
    ratio = options.feature_selection_ratio;
    validateattributes(ratio, {'numeric'}, ...
        {'real','finite','vector','nonempty','>',0,'<=',1});
    if isscalar(ratio), ratio = repmat(ratio,1,numel(dimensions)); end
    if numel(ratio) ~= numel(dimensions)
        error('FedARMUFS:Options', 'Specify one retention ratio or one per view.');
    end
    config = options;
    config.feature_dimensions = dimensions;
    config.feature_selection_ratio = double(ratio(:)');
    config.num_clients = double(num_clients);
    config.anchor_counts = max(2,ceil(options.anchor_ratio * dimensions));
    config.anchor_counts(dimensions == 1) = 1; % Eq. (4).
    config.num_selected = max(1,ceil(config.feature_selection_ratio .* dimensions));
    config.client_weight = 1 / num_clients;
    % Eqs. (31)-(32): conservative replace-one-client sensitivity.
    config.sensitivity = 2 * options.clip_norm / num_clients;
    config.aggregate_noise_std = 0;
    config.client_noise_std = 0;
    config.gaussian_delta = NaN; % No DP claim in non-private reference mode.
    if options.dp_enabled
        config.aggregate_noise_std = config.sensitivity * ...
            sqrt(2 * log(1.25/options.delta)) / options.epsilon;
        config.client_noise_std = config.aggregate_noise_std / sqrt(num_clients);
        % Analytic Gaussian privacy profile, also checking epsilon=1 endpoint.
        % Phi(x) = erfc(-x/sqrt(2))/2; no Statistics Toolbox required.
        ratio_sd = config.aggregate_noise_std / config.sensitivity;
        a = 1/(2*ratio_sd) - options.epsilon*ratio_sd;
        b = -1/(2*ratio_sd) - options.epsilon*ratio_sd;
        config.gaussian_delta = max(0, ...
            0.5*erfc(-a/sqrt(2)) - exp(options.epsilon)*0.5*erfc(-b/sqrt(2)));
        if config.gaussian_delta > options.delta
            error('FedARMUFS:Calibration', 'Gaussian privacy profile exceeds delta.');
        end
    end
end
