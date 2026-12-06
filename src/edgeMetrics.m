function M = edgeMetrics(detected, reference, p)
% EDGEMETRICS  Precision, recall, and F1 at a Chebyshev tolerance, plus
% localization and the share of detections that land in flat regions.
% A detection within `tolerance` of a reference pixel is a true positive
% for precision. A reference pixel within `tolerance` of a detection is a
% true positive for recall. The same convention as Class Project 3.
% Distances are capped at p.distCap so a missed edge cannot dominate the mean.

    if nargin < 3
        p = projectParams();
    end
    margin = ceil(p.cannySigma);
    detected = clearBorder(detected ~= 0, margin);
    reference = clearBorder(reference ~= 0, margin);

    refNear = dilateMask(reference, p.tolerance);
    detNear = dilateMask(detected, p.tolerance);
    nDet = nnz(detected);
    nRef = nnz(reference);
    if nDet == 0
        precision = 0;
    else
        precision = nnz(detected & refNear) / nDet;
    end
    if nRef == 0
        recall = 0;
    else
        recall = nnz(reference & detNear) / nRef;
    end
    if precision + recall == 0
        f1 = 0;
    else
        f1 = 2 * precision * recall / (precision + recall);
    end

    distToRef = chebyshevDistance(reference, p.distCap);
    distToDet = chebyshevDistance(detected, p.distCap);
    M.precision = precision;
    M.recall = recall;
    M.f1 = f1;
    M.locDet = cappedMean(distToRef, detected, p.distCap);
    M.locRef = cappedMean(distToDet, reference, p.distCap);
    if nDet == 0
        M.falseFlat = 0;
    else
        M.falseFlat = nnz(detected & distToRef > p.flatRadius) / nDet;
    end
    M.nDet = nDet;
    M.nRef = nRef;
end

function d = cappedMean(distMap, mask, cap)
    if ~any(mask(:))
        d = cap;
        return;
    end
    vals = distMap(mask);
    vals(isinf(vals)) = cap;
    d = mean(vals);
end

function D = chebyshevDistance(mask, cap)
    D = inf(size(mask));
    D(mask) = 0;
    current = mask ~= 0;
    kernel = ones(3, 3);
    for r = 1:cap
        grown = conv2(double(current), kernel, 'same') > 0;
        wave = grown & isinf(D);
        D(wave) = r;
        current = grown;
    end
end

function B = dilateMask(B, radius)
    B = B ~= 0;
    if radius < 1
        return;
    end
    kernel = ones(2 * radius + 1, 2 * radius + 1);
    B = conv2(double(B), kernel, 'same') > 0;
end

function B = clearBorder(B, margin)
    if margin < 1
        return;
    end
    B(1:margin, :) = false;
    B(end-margin+1:end, :) = false;
    B(:, 1:margin) = false;
    B(:, end-margin+1:end) = false;
end
