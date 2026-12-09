function result = fedarmufs_server(messages,config)
%FEDARMUFS_SERVER Sum all K messages and rank within each view (23)-(24).
%   This is the arithmetic SUM boundary of a simulation. A deployment must
%   replace it with a secure-sum protocol hiding individual client messages.
%   The caller is responsible for authenticating one message per client.
    if ~iscell(messages) || ~isvector(messages) || numel(messages) ~= config.num_clients
        error('FedARMUFS:Participation', ...
            'All %d configured clients must participate; the round is aborted.', ...
            config.num_clients);
    end
    D = sum(config.feature_dimensions);
    aggregate = zeros(D,1);
    for k = 1:config.num_clients
        value = messages{k};
        if ~isnumeric(value) || ~isreal(value) || ~isvector(value) || ...
                numel(value) ~= D || any(~isfinite(value(:)))
            error('FedARMUFS:Message', 'Client %d has a missing or invalid upload.',k);
        end
        aggregate = aggregate + double(value(:));
    end
    if any(~isfinite(aggregate))
        error('FedARMUFS:Message', 'Non-finite aggregate; inspect message scaling.');
    end
    clear messages
    V = numel(config.feature_dimensions);
    scores = cell(1,V); selected = cell(1,V); position = 1;
    for v = 1:V
        d = config.feature_dimensions(v);
        scores{v} = aggregate(position:position+d-1);
        % Public tie rule: descending score, then ascending original index.
        [~,ranking] = sortrows([-scores{v},(1:d)'],[1 2]);
        selected{v} = ranking(1:config.num_selected(v));
        position = position+d;
    end
    result = struct('global_scores',{scores},'selected_features',{selected}, ...
        'config',config,'implementation','single-process secure-sum simulation');
end
