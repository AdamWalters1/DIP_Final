function J = bilateralFilter(I, sigmaS, sigmaR)
% BILATERALFILTER  Spatial Gaussian times a range Gaussian (Tomasi 1998).
% Paper Reading 2. Neighbors far in intensity, such as the two sides of an
% edge, get a small weight, so the filter averages flats and keeps steps.
% sigmaR is in gray levels of an image scaled to 0..255.
    if nargin < 3
        p = projectParams();
        sigmaS = p.bilateralSpatial;
        sigmaR = p.bilateralRange;
    end
    I = double(I);
    r = max(1, ceil(2 * sigmaS));
    P = replicatePad(I, r, r);
    [h, w] = size(I);
    acc = zeros(h, w);
    wsum = zeros(h, w);
    for dy = -r:r
        for dx = -r:r
            patch = P((r + 1 + dy):(r + h + dy), (r + 1 + dx):(r + w + dx));
            spatial = exp(-(dx * dx + dy * dy) / (2 * sigmaS ^ 2));
            range = exp(-((patch - I) .^ 2) / (2 * sigmaR ^ 2));
            wgt = spatial * range;
            acc = acc + wgt .* patch;
            wsum = wsum + wgt;
        end
    end
    J = acc ./ wsum;
end
