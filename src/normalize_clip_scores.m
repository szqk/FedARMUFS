function q = normalize_clip_scores(scores,C)
%NORMALIZE_CLIP_SCORES Shift, normalize per view, then jointly clip (17)-(18).
    validateattributes(C, {'numeric'}, {'real','finite','scalar','positive'});
    q = [];
    for v = 1:numel(scores)
        s = scores{v}(:);
        validateattributes(s, {'numeric'}, {'real','finite','vector','nonempty'});
        shifted = s-min(s);
        scale = norm(shifted,2);
        if scale > 0, shifted = shifted/scale; end
        q = [q; shifted]; %#ok<AGROW>
    end
    scale = norm(q,2);
    if scale > C, q = q*(C/scale); end
end
