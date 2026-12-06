function [E, info] = cannyEdges(I, sigma)
% CANNYEDGES  Canny detector used for every condition in the study.
% The gradient, non-maximum suppression, and hysteresis follow the
% ECE 4580 Class Project 3 implementation. The threshold rule is the part
% that changed. On a flat test chart the 70th percentile of the raw
% magnitude is about 0, so that rule marks noise. The high threshold is
% instead a fixed fraction of a high percentile of the thinned ridge.
% sigma and that fraction are the same for every preprocessing arm.

    if nargin < 2 || isempty(sigma)
        sigma = projectParams().cannySigma;
    end
    p = projectParams();
    I = double(I);
    [dGx, dGy] = dogKernels(sigma);
    Ix = filterReplicate(I, dGx);
    Iy = filterReplicate(I, dGy);
    mag = hypot(Ix, Iy);
    ang = atan2(Iy, Ix);
    nms = nonMaxSuppression(mag, ang);

    ridge = nms(nms > 0);
    if isempty(ridge)
        tHigh = 0;
    else
        tHigh = p.cannyPeakFraction * percentile(ridge, p.cannyPeakPercentile);
    end
    tLow = p.cannyLowRatio * tHigh;

    margin = ceil(sigma);
    edges = clearBorder(hysteresis(nms, tLow, tHigh), margin);

    E = edges;
    if nargout > 1
        info.tLow = tLow;
        info.tHigh = tHigh;
        info.sigma = sigma;
        info.magnitude = mag;
        info.nms = nms;
    end
end

function [dGx, dGy] = dogKernels(sigma)
    r = ceil(4 * sigma);
    [colOff, rowOff] = meshgrid(-r:r, -r:r);
    G = exp(-(colOff .^ 2 + rowOff .^ 2) / (2 * sigma ^ 2));
    G = G / sum(G(:));
    dGx = (-colOff / (sigma ^ 2)) .* G;
    dGy = (-rowOff / (sigma ^ 2)) .* G;
    dGx = dGx - mean(dGx(:));
    dGy = dGy - mean(dGy(:));
end

function Y = filterReplicate(I, K)
    [km, kn] = size(K);
    py = floor(km / 2);
    px = floor(kn / 2);
    padded = replicatePad(I, py, px);
    Y = conv2(padded, rot90(K, 2), 'valid');
end

function nms = nonMaxSuppression(mag, ang)
    [m, n] = size(mag);
    P = replicatePad(mag, 1, 1);
    E = P(2:end-1, 3:end);
    W = P(2:end-1, 1:end-2);
    N = P(1:end-2, 2:end-1);
    S = P(3:end, 2:end-1);
    SE = P(3:end, 3:end);
    NW = P(1:end-2, 1:end-2);
    SW = P(3:end, 1:end-2);
    NE = P(1:end-2, 3:end);

    a = mod(ang, pi);
    d0 = (a < pi / 8) | (a >= 7 * pi / 8);
    d45 = (a >= pi / 8) & (a < 3 * pi / 8);
    d90 = (a >= 3 * pi / 8) & (a < 5 * pi / 8);
    d135 = (a >= 5 * pi / 8) & (a < 7 * pi / 8);

    keep = false(m, n);
    keep(d0) = mag(d0) >= E(d0) & mag(d0) > W(d0);
    keep(d45) = mag(d45) >= SE(d45) & mag(d45) > NW(d45);
    keep(d90) = mag(d90) >= S(d90) & mag(d90) > N(d90);
    keep(d135) = mag(d135) >= SW(d135) & mag(d135) > NE(d135);
    keep = keep & (mag > 0);

    nms = zeros(m, n);
    nms(keep) = mag(keep);
end

function edges = hysteresis(nms, tLow, tHigh)
    strong = nms >= tHigh & nms > 0;
    weak = nms >= tLow & nms > 0;
    edges = strong;
    kernel = ones(3, 3);
    changed = true;
    while changed
        grown = conv2(double(edges), kernel, 'same') > 0;
        newEdges = (grown & weak) | strong;
        changed = any(newEdges(:) ~= edges(:));
        edges = newEdges;
    end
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

function p = percentile(x, pct)
    x = sort(x(:));
    n = numel(x);
    if n == 0
        p = 0;
        return;
    end
    idx = max(1, min(n, ceil((pct / 100) * n)));
    p = x(idx);
end
