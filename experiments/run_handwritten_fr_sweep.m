function summary = run_handwritten_fr_sweep(num_runs, output_dir)
%RUN_HANDWRITTEN_FR_SWEEP Evaluate FedARMUFS over feature-retention ratios.
%   SUMMARY = RUN_HANDWRITTEN_FR_SWEEP() evaluates FR=0.1:0.1:0.9 on the
%   bundled HandWritten dataset using five balanced IID clients. Metrics and
%   runtime columns contain arithmetic means over 30 independently seeded
%   runs. Standard deviations are not calculated. Only aggregate means are
%   saved, without per-run metric records.
%
%   SUMMARY = RUN_HANDWRITTEN_FR_SWEEP(NUM_RUNS, OUTPUT_DIR) changes the run
%   count and output directory. The output contains only mean metrics and
%   mean timing values in HandWritten_FR_sweep_mean.csv.

    if nargin < 1 || isempty(num_runs), num_runs = 30; end
    root = fileparts(fileparts(mfilename('fullpath')));
    if nargin < 2 || isempty(output_dir)
        output_dir = fullfile(root,'results');
    end
    validateattributes(num_runs,{'numeric'}, ...
        {'real','finite','scalar','integer','positive'});
    if ~isfolder(output_dir), mkdir(output_dir); end
    addpath(fullfile(root,'src'));

    data_file = fullfile(root,'data','HandWritten.mat');
    if exist(data_file,'file') ~= 2
        error('FedARMUFS:Data','Dataset file not found: %s',data_file);
    end
    data = load(data_file);
    if ~isfield(data,'X') || ~isfield(data,'Y')
        error('FedARMUFS:Data','HandWritten.mat must contain X and Y.');
    end
    [X,~,n] = validate_multiview(data.X);
    Y = data.Y(:);
    validateattributes(Y,{'numeric'},{'real','finite','vector','numel',n});

    K = 5;
    fr_values = 0.1:0.1:0.9;
    edges = round(linspace(0,n,K+1));
    acc_mean = zeros(numel(fr_values),1);
    nmi_mean = zeros(numel(fr_values),1);
    fit_time_mean = zeros(numel(fr_values),1);
    trial_time_mean = zeros(numel(fr_values),1);

    for fr_index = 1:numel(fr_values)
        fr = fr_values(fr_index);
        options = struct('anchor_ratio',0.04,'lambda',1,'gamma',1, ...
            'max_iter',100,'tol',0.01,'zeta',0.9, ...
            'feature_selection_ratio',fr,'standardize_features',true, ...
            'clip_norm',1,'epsilon',1,'delta',1e-5,'dp_enabled',true);
        acc_runs = zeros(num_runs,1);
        nmi_runs = zeros(num_runs,1);
        fit_times = zeros(num_runs,1);
        trial_times = zeros(num_runs,1);

        for run_index = 1:num_runs
            run_seed = 3042 + run_index;
            trial_clock = tic;
            rng(run_seed,'twister');
            order = randperm(n);
            clients = cell(K,1);
            for k = 1:K
                rows = order(edges(k)+1:edges(k+1));
                clients{k} = cellfun(@(view)view(rows,:),X, ...
                    'UniformOutput',false);
            end

            fit_clock = tic;
            result = fedarmufs_fit(clients,@afrc_local_scorer,options);
            fit_times(run_index) = toc(fit_clock);

            % Use the same single-start K-means seed policy across FR values.
            rng(run_seed,'twister');
            [acc_runs(run_index),nmi_runs(run_index)] = ...
                evaluate_selected_features(X,result.selected_features,Y, ...
                1,options.standardize_features,true,200);
            trial_times(run_index) = toc(trial_clock);
        end

        acc_mean(fr_index) = 100*mean(acc_runs);
        nmi_mean(fr_index) = 100*mean(nmi_runs);
        fit_time_mean(fr_index) = mean(fit_times);
        trial_time_mean(fr_index) = mean(trial_times);
        fprintf('Completed FR=%.1f over %d runs.\n',fr,num_runs);
    end

    summary = table(fr_values(:),repmat(K,numel(fr_values),1), ...
        repmat(num_runs,numel(fr_values),1),acc_mean,nmi_mean, ...
        fit_time_mean,trial_time_mean, ...
        'VariableNames',{'FR','Clients','Runs','ACC_mean_percent', ...
        'NMI_geometric_mean_percent','FedARMUFS_fit_mean_seconds', ...
        'End_to_end_trial_mean_seconds'});
    writetable(summary,fullfile(output_dir, ...
        'HandWritten_FR_sweep_mean.csv'));

    fprintf('\nHandWritten FedARMUFS FR sweep, mean over %d runs\n',num_runs);
    disp(summary);
end
