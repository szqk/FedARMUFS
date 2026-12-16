function varargout = FedARMUFS(data_file)
%FEDARMUFS Run the 30-trial HandWritten example with five clients and FR=0.40.
%   FedARMUFS prints the 30-run mean ACC and NMI as percentages.
%   [ACC,NMI] = FedARMUFS returns the means as fractions in [0,1].
%   Each client partition is scored locally with AFRC. Labels are used only
%   for offline evaluation. No figures, logs, or result files are written.

    nargoutchk(0,2);
    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root,'src'));
    if nargin < 1 || isempty(data_file)
        data_file = fullfile(root,'data','HandWritten.mat');
    end
    if exist(data_file,'file') ~= 2
        error('FedARMUFS:Data','Dataset file not found: %s',data_file);
    end
    data = load(data_file);
    if ~isfield(data,'X') || ~(isfield(data,'Y') || isfield(data,'y'))
        error('FedARMUFS:Data','The MAT file must contain X and labels Y or y.');
    end
    [X,~,n] = validate_multiview(data.X);
    if isfield(data,'Y'), Y = data.Y(:); else, Y = data.y(:); end
    validateattributes(Y,{'numeric'},{'real','finite','vector','numel',n});

    K = 5;
    if n < 2*K
        error('FedARMUFS:Data','At least two samples per client are required.');
    end
    options = struct('anchor_ratio',0.04,'lambda',1,'gamma',1, ...
        'max_iter',100,'tol',0.01,'zeta',0.9, ...
        'feature_selection_ratio',0.40,'standardize_features',true, ...
        'clip_norm',1,'epsilon',1,'delta',1e-5,'dp_enabled',true);

    num_runs = 30;
    edges = round(linspace(0,n,K+1));
    acc_runs = zeros(num_runs,1);
    nmi_runs = zeros(num_runs,1);
    for run_index = 1:num_runs
        rng(3042+run_index,'twister');
        order = randperm(n);
        clients = cell(K,1);
        for k = 1:K
            rows = order(edges(k)+1:edges(k+1));
            clients{k} = cellfun(@(view)view(rows,:),X,'UniformOutput',false);
        end

        result = fedarmufs_fit(clients,@afrc_local_scorer,options);
        rng(3042+run_index,'twister');
        [acc_runs(run_index),nmi_runs(run_index)] = evaluate_selected_features( ...
            X,result.selected_features,Y,1,options.standardize_features,true,200);
    end

    ACC = mean(acc_runs);
    NMI = mean(nmi_runs);
    fprintf('ACC = %.4f%%\nNMI = %.4f%%\n',100*ACC,100*NMI);
    if nargout >= 1, varargout{1} = ACC; end
    if nargout >= 2, varargout{2} = NMI; end
end
