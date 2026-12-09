function [acc, nmi, contingency] = clustering_metrics(ground_truth, cluster_labels)
%CLUSTERING_METRICS Calculate clustering ACC and NMI.
%   ACC uses the optimal one-to-one mapping between cluster IDs and ground
%   truth IDs.  NMI uses MI/sqrt(H(ground_truth)*H(cluster_labels)).

    ground_truth = ground_truth(:);
    cluster_labels = cluster_labels(:);

    if isempty(ground_truth)
        error('ground_truth must not be empty.');
    end
    if numel(ground_truth) ~= numel(cluster_labels)
        error('ground_truth and cluster_labels must have the same length.');
    end

    [~, ~, true_ids] = unique(ground_truth);
    [~, ~, predicted_ids] = unique(cluster_labels);
    num_true_classes = max(true_ids);
    num_predicted_clusters = max(predicted_ids);

    contingency = accumarray([true_ids, predicted_ids], 1, ...
        [num_true_classes, num_predicted_clusters]);
    num_samples = sum(contingency(:));

    % ACC: find the maximum-weight bipartite matching in the contingency
    % matrix.  Padding makes the implementation valid when the two counts
    % are not equal.
    matrix_size = max(num_true_classes, num_predicted_clusters);
    padded_contingency = zeros(matrix_size);
    padded_contingency(1:num_true_classes, 1:num_predicted_clusters) = contingency;
    assignment = hungarian_minimum(max(padded_contingency(:)) - padded_contingency);
    acc = sum(padded_contingency(sub2ind([matrix_size, matrix_size], ...
        (1:matrix_size)', assignment))) / num_samples;

    % NMI: normalized mutual information with geometric-mean normalization.
    joint_probability = contingency / num_samples;
    true_probability = sum(joint_probability, 2);
    predicted_probability = sum(joint_probability, 1)';
    [true_index, predicted_index] = find(joint_probability > 0);
    nonzero_joint = joint_probability(joint_probability > 0);
    expected_probability = true_probability(true_index) .* ...
        predicted_probability(predicted_index);
    mutual_information = sum(nonzero_joint .* log(nonzero_joint ./ expected_probability));
    true_entropy = -sum(true_probability(true_probability > 0) .* ...
        log(true_probability(true_probability > 0)));
    predicted_entropy = -sum(predicted_probability(predicted_probability > 0) .* ...
        log(predicted_probability(predicted_probability > 0)));

    if true_entropy <= eps && predicted_entropy <= eps
        nmi = 1;
    elseif true_entropy <= eps || predicted_entropy <= eps
        nmi = 0;
    else
        nmi = mutual_information / sqrt(true_entropy * predicted_entropy);
        nmi = min(max(nmi, 0), 1); % Avoid negligible floating-point drift.
    end
end

function assignment = hungarian_minimum(cost)
%HUNGARIAN_MINIMUM Solve a square minimum-cost assignment problem.
%   This local implementation avoids relying on an additional matching
%   toolbox.  assignment(i) is the column assigned to row i.

    n = size(cost, 1);
    u = zeros(n + 1, 1);
    v = zeros(n + 1, 1);
    p = zeros(n + 1, 1);
    way = zeros(n + 1, 1);

    for i = 1:n
        p(1) = i;
        j0 = 1;
        min_value = inf(n + 1, 1);
        used = false(n + 1, 1);

        while true
            used(j0) = true;
            i0 = p(j0);
            delta = inf;
            j1 = 1;

            for j = 2:n + 1
                if ~used(j)
                    current = cost(i0, j - 1) - u(i0 + 1) - v(j);
                    if current < min_value(j)
                        min_value(j) = current;
                        way(j) = j0;
                    end
                    if min_value(j) < delta
                        delta = min_value(j);
                        j1 = j;
                    end
                end
            end

            for j = 1:n + 1
                if used(j)
                    u(p(j) + 1) = u(p(j) + 1) + delta;
                    v(j) = v(j) - delta;
                else
                    min_value(j) = min_value(j) - delta;
                end
            end

            j0 = j1;
            if p(j0) == 0
                break;
            end
        end

        while true
            j1 = way(j0);
            p(j0) = p(j1);
            j0 = j1;
            if j0 == 1
                break;
            end
        end
    end

    assignment = zeros(n, 1);
    for j = 2:n + 1
        assignment(p(j)) = j - 1;
    end
end
