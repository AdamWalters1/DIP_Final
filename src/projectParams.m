function p = projectParams()
% PROJECTPARAMS  Fixed settings for every arm of the study.
% Nothing here is chosen by maximizing F1. Canny's sigma and threshold
% rule stay frozen so a change in the edge map comes from preprocessing.
% The pipeline cuts separate noise types; self-check prints the measured
% scores that those cuts sit between.

    p.cannySigma = 1.5;
    p.cannyLowRatio = 0.40;
    % High threshold = this fraction of a high percentile of the NMS ridge.
    % A percentile of the raw magnitude is ~0 on flat synthetic regions,
    % which would let every noise pixel through.
    p.cannyPeakFraction = 0.12;
    p.cannyPeakPercentile = 98;

    p.gamma = 0.6;
    p.agcwdAlpha = 0.5;
    p.claheTiles = [8 8];
    p.claheClip = 0.01;

    p.gaussSigma = 1.0;
    p.medianWindow = 3;
    p.bilateralSpatial = 2;
    p.bilateralRange = 25;       % gray levels, image in 0..255
    p.diffusionIters = 12;
    p.diffusionKappa = 30;
    p.diffusionLambda = 0.20;

    p.tolerance = 1;             % Chebyshev pixels
    p.flatRadius = 3;            % detections farther than this are flat-region errors
    p.distCap = 8;

    p.dimScale = 0.30;
    p.lowLo = 100;
    p.lowHi = 150;

    % Impulse: sparse pixels stuck at 0 or 255. Gaussian: residual everywhere.
    p.impulseMinFraction = 0.004;
    p.impulseMaxGaussianScore = 10;
    % 2 sits between cameraman texture (median residual about 1) and
    % Gaussian noise of sigma 5 (median residual about 3).
    p.gaussianMinScore = 2;
    % 98th percentile below this means the bright content is still dark.
    % Mean luminance is the wrong test: a bright square on a black field
    % has a low mean and is not a dim image.
    p.dimBrightPercent = 98;
    p.dimBrightMax = 100;
    p.lowStdMax = 35;

    p.gaussLevels = [5 15 30];
    p.impulseLevels = [0.01 0.05 0.10];
end
