function summary = run_handwritten_table8(num_runs, output_dir)
%RUN_HANDWRITTEN_TABLE8 Re-evaluate the HandWritten row of Table 8.
%   SUMMARY = RUN_HANDWRITTEN_TABLE8() evaluates private, non-private,
%   random-selection, and AllFea settings on the bundled UCI Multiple
%   Features data. The experiment uses 30 independently seeded runs by
%   default, FR=0.40 in each view, five balanced IID clients, the bundled
%   local AFRC scorer, and one reference_kmeans K-means++ initialization per
%   evaluation with a 200-iteration limit. ACC/NMI are calculated after
%   feature-wise z-scoring and row-wise L2 normalization, except for the
%   separately labelled raw-AllFea diagnostic row.
%
%   The script writes only the 30-run ACC/NMI/SNR records and their summary
%   to OUTPUT_DIR. It uses no labels for feature scoring or selection.

    if nargin < 1 || isempty(num_runs), num_runs = 30; end
    if nargin < 2 || isempty(output_dir)
        root = fileparts(fileparts(mfilename('fullpath')));
        output_dir = fullfile(root,'results');
    else
        root = fileparts(fileparts(mfilename('fullpath')));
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
    [X,dimensions,n] = validate_multiview(data.X);
    Y = data.Y(:);
    validateattributes(Y,{'numeric'},{'real','finite','vector','numel',n});

    K = 5;
    num_clusters = numel(unique(Y));
    options = struct('anchor_ratio',0.04,'lambda',1,'gamma',1, ...
        'max_iter',100,'tol',0.01,'zeta',0.9, ...
        'feature_selection_ratio',0.40,'standardize_features',true, ...
        'clip_norm',1,'epsilon',1,'delta',1e-5,'dp_enabled',true);
    nonprivate_options = options;
    nonprivate_options.dp_enabled = false;
    private_config = fedarmufs_config(dimensions,K,options);
    num_kmeans_starts = 1;
    max_kmeans_iter = 200;
    methods = {'Private','Non-private','Random', ...
        'AllFea-normalized','AllFea-raw'};
    values = nan(num_runs,numel(methods),3);
    snr = nan(num_runs,1);
    seeds = (3042 + (1:num_runs))';

    edges = round(linspace(0,n,K+1));
    for run_index = 1:num_runs
        run_seed = seeds(run_index);
        rng(run_seed,'twister');
        order = randperm(n);
        clients = cell(K,1);
        for k = 1:K
            rows = order(edges(k)+1:edges(k+1));
            clients{k} = cellfun(@(view)view(rows,:),X,'UniformOutput',false);
        end

        % Preserve the main program's RNG sequence after partitioning. Reset
        % to that same state so private and non-private runs share identical
        % AFRC initializations and aggregation masks.
        fit_rng_state = rng;
        rng(fit_rng_state);
        private_result = fedarmufs_fit(clients,@afrc_local_scorer,options);
        rng(fit_rng_state);
        nonprivate_result = fedarmufs_fit(clients,@afrc_local_scorer,nonprivate_options);

        % The non-private aggregate is the clean mean clipped score vector.
        % This evaluates SNR = ||q_bar||_2^2 / (D sigma_agg^2).
        q_bar = vertcat(nonprivate_result.global_scores{:});
        snr(run_index) = sum(q_bar.^2) / ...
            (sum(dimensions) * private_config.aggregate_noise_std^2);

        random_stream = RandStream('mt19937ar','Seed',run_seed+200000);
        random_features = cell(1,numel(X));
        for v = 1:numel(X)
            count = max(1,ceil(0.40*dimensions(v)));
            order_v = randperm(random_stream,dimensions(v));
            random_features{v} = order_v(1:count);
        end
        all_features = cellfun(@(d)1:d,num2cell(dimensions), ...
            'UniformOutput',false);

        selected = {private_result.selected_features, ...
            nonprivate_result.selected_features, random_features, ...
            all_features,all_features};
        for method_index = 1:numel(methods)
            % A single common K-means++ initialization seed is used for all
            % methods in each run, as in the accompanying AllFea diagnostic.
            rng(run_seed,'twister');
            standardize = method_index ~= 5;
            row_normalize = method_index ~= 5;
            [acc,~,cluster_labels] = evaluate_selected_features( ...
                X,selected{method_index},Y,num_kmeans_starts, ...
                standardize,row_normalize,max_kmeans_iter);
            [~,nmi_geometric,contingency] = ...
                clustering_metrics(Y,cluster_labels);
            nmi_ptfs = ptfs_nmi(contingency);
            values(run_index,method_index,:) = ...
                [100*acc,100*nmi_geometric,100*nmi_ptfs];
        end
        fprintf('Completed HandWritten run %d/%d (seed %d).\n', ...
            run_index,num_runs,run_seed);
    end

    means = squeeze(mean(values,1));
    if num_runs > 1
        deviations = squeeze(std(values,0,1));
    else
        deviations = nan(size(means));
    end
    summary = table(methods(:),means(:,1),deviations(:,1), ...
        means(:,2),deviations(:,2),means(:,3),deviations(:,3), ...
        'VariableNames',{'Method','ACC_mean_percent','ACC_std_percent', ...
        'NMI_geometric_mean_percent','NMI_geometric_std_percent', ...
        'NMI_PTFS_mean_percent','NMI_PTFS_std_percent'});
    summary.Sigma_agg = [private_config.aggregate_noise_std;NaN;NaN;NaN;NaN];
    summary.SNR_mean = [mean(snr);NaN;NaN;NaN;NaN];
    summary.SNR_std = [std(snr,0);NaN;NaN;NaN;NaN];

    run_id = repelem((1:num_runs)',numel(methods));
    seed = repelem(seeds,numel(methods));
    run_id = run_id(:);
    seed = seed(:);
    method = repmat(methods(:),num_runs,1);
    run_acc = reshape(permute(values(:,:,1),[2 1]),[],1);
    run_nmi_geometric = reshape(permute(values(:,:,2),[2 1]),[],1);
    run_nmi_ptfs = reshape(permute(values(:,:,3),[2 1]),[],1);
    run_snr = nan(num_runs,numel(methods));
    run_snr(:,1) = snr;
    run_snr = reshape(run_snr.',[],1);
    run_sigma = repmat(summary.Sigma_agg,num_runs,1);
    run_records = table(run_id,seed,method,run_acc,run_nmi_geometric, ...
        run_nmi_ptfs,run_sigma,run_snr, ...
        'VariableNames',{'Run','Seed','Method','ACC_percent', ...
        'NMI_geometric_percent','NMI_PTFS_percent','Sigma_agg','SNR'});
    writetable(run_records,fullfile(output_dir,'HandWritten_Table8_runs.csv'));
    writetable(summary,fullfile(output_dir,'HandWritten_Table8_summary.csv'));

    fprintf('\nHandWritten Table 8 re-evaluation (%d runs)\n',num_runs);
    fprintf('sigma_agg = %.4f; SNR = %.6g +/- %.6g\n', ...
        private_config.aggregate_noise_std,mean(snr),std(snr,0));
    disp(summary);
end

function value = ptfs_nmi(contingency)
%PTFS_NMI Normalized mutual information with max-entropy normalization.
    total = sum(contingency(:));
    joint = contingency/total;
    true_probability = sum(joint,2);
    cluster_probability = sum(joint,1)';
    [true_index,cluster_index] = find(joint > 0);
    nonzero_joint = joint(joint > 0);
    expected = true_probability(true_index).*cluster_probability(cluster_index);
    mutual_information = sum(nonzero_joint.*log(nonzero_joint./expected));
    true_entropy = -sum(true_probability(true_probability > 0).* ...
        log(true_probability(true_probability > 0)));
    cluster_entropy = -sum(cluster_probability(cluster_probability > 0).* ...
        log(cluster_probability(cluster_probability > 0)));
    denominator = max(true_entropy,cluster_entropy);
    if denominator <= eps
        value = double(true_entropy <= eps && cluster_entropy <= eps);
    else
        value = mutual_information/denominator;
    end
    value = min(max(value,0),1);
end
