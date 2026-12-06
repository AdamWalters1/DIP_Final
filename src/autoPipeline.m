function [J, info] = autoPipeline(I)
% AUTOPIPELINE  Choose a preprocess without being told the degradation.
% Impulse noise is a sparse set of pixels stuck at 0 or 255, removed with
% a median before any contrast stretch. Gaussian noise is judged from the
% median absolute residual. A later contrast stretch amplifies whatever
% residual that noise leaves behind, so when the scene is dim or flat the
% contrast stage runs first and anisotropic diffusion runs after it.
% Diffusion is the Gaussian smoother checked in experiment 2; the median
% is the impulse smoother.
%
% Dim versus low-contrast uses the bright end of the histogram, not the
% mean. A bright object on a dark background has a low mean either way.

    I = double(I);
    med = applyDenoise(I, 'median');
    absRes = abs(I - med);
    impulseLike = (I <= 1 | I >= 254) & absRes >= 35;
    info.impulseScore = mean(impulseLike(:));
    info.gaussianScore = median(absRes(:));
    p = projectParams();

    if info.impulseScore >= p.impulseMinFraction && ...
            info.gaussianScore <= p.impulseMaxGaussianScore
        info.denoise = 'median';
        info.contrast = contrastChoice(med);
        J = applyContrast(med, info.contrast);
        info.label = joinStages('median', info.contrast);
    elseif info.gaussianScore >= p.gaussianMinScore
        % Diffusion only. A contrast stage helps the weakest edges and adds
        % false edges on the strong ones, so it is not the default. Experiment
        % 3 measures both orders of that pair.
        info.denoise = 'diffusion';
        info.contrast = 'none';
        J = applyDenoise(I, 'diffusion');
        info.label = 'auto:diffusion';
    else
        info.denoise = 'none';
        info.contrast = contrastChoice(I);
        J = applyContrast(I, info.contrast);
        info.label = joinStages(info.contrast, 'none');
    end
    info.mean = mean(J(:));
    info.std = std(double(I(:)));
end

function method = contrastChoice(I)
    p = projectParams();
    bright = samplePercentile(I, p.dimBrightPercent);
    if bright < p.dimBrightMax
        method = 'agcwd';
    elseif std(I(:)) < p.lowStdMax
        method = 'clahe';
    else
        method = 'none';
    end
end

function label = joinStages(first, second)
    if strcmp(first, 'none') && strcmp(second, 'none')
        label = 'auto:none';
    elseif strcmp(first, 'none')
        label = ['auto:' second];
    elseif strcmp(second, 'none')
        label = ['auto:' first];
    else
        label = sprintf('auto:%s_then_%s', first, second);
    end
end

function pctl = samplePercentile(x, pct)
    x = sort(x(:));
    n = numel(x);
    idx = max(1, min(n, ceil((pct / 100) * n)));
    pctl = x(idx);
end
