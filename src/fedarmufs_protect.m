function message = fedarmufs_protect(scores,config,private_context)
%FEDARMUFS_PROTECT Protect one client's supplied feature scores.
%   This function performs no local model fitting and accepts no labels.
%   The context holds a simulation mask and a separate Gaussian RandStream.
    [scores,dimensions] = validate_feature_scores(scores);
    if ~isequal(dimensions,config.feature_dimensions)
        error('FedARMUFS:Schema','Scores do not match the shared feature schema.');
    end
    if ~isstruct(private_context) || ~isfield(private_context,'mask_vector') || ...
            ~isfield(private_context,'noise_stream') || ...
            ~isa(private_context.noise_stream,'RandStream')
        error('FedARMUFS:Context','A mask_vector and noise RandStream are required.');
    end
    mask = private_context.mask_vector;
    validateattributes(mask,{'numeric'},{'real','finite','vector'});
    if numel(mask) ~= sum(dimensions)
        error('FedARMUFS:Context','The mask must contain sum(d_v) coordinates.');
    end
    q = normalize_clip_scores(scores,config.clip_norm);
    noise = config.client_noise_std * ...
        randn(private_context.noise_stream,numel(q),1);
    % Weight before perturbation. No division by K is needed at the server.
    message = config.client_weight*q + noise + double(mask(:));
end
