function scores = afrc_feature_scores(G, zeta)
%AFRC_FEATURE_SCORES Compute the published anchor-scale spectral scores.
%   Implements the expression in Liu et al., IEEE TIP 34 (2025), Eq. (15):
%   s = G' * ((I-r*A)^(-1)-I) * 1, A=G*G', r=zeta/||A||_2.
%   The solve is evaluated without explicitly forming a matrix inverse.

    if ~iscell(G) || isempty(G) || ~isscalar(zeta) || ...
            ~isfinite(zeta) || zeta <= 0 || zeta >= 1
        error('AFRC:ScoringInput','Provide relationship matrices and 0<zeta<1.');
    end
    scores = cell(size(G));
    for v = 1:numel(G)
        Gv = double(G{v});
        if ~ismatrix(Gv) || isempty(Gv) || any(~isfinite(Gv(:)))
            error('AFRC:ScoringInput','Each G view must be a finite matrix.');
        end
        anchors = size(Gv,1);
        gram = Gv*Gv';
        spectral_norm = norm(gram,2);
        if spectral_norm <= 0
            scores{v} = zeros(size(Gv,2),1);
            continue;
        end
        damping = zeta/spectral_norm;
        system = eye(anchors) - damping*gram;
        path_sum = system \ (damping*gram*ones(anchors,1));
        scores{v} = Gv'*path_sum;
    end
end
