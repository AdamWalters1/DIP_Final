function J = gaussBlur(I, sigma)
% GAUSSBLUR  Separable Gaussian, replicate borders, unit-sum kernel.
    if nargin < 2
        sigma = projectParams().gaussSigma;
    end
    I = double(I);
    if sigma <= 0
        J = I;
        return;
    end
    r = max(1, ceil(4 * sigma));
    x = -r:r;
    g = exp(-(x .^ 2) / (2 * sigma ^ 2));
    g = g / sum(g);
    P = replicatePad(I, r, r);
    J = conv2(g', g, P, 'valid');
end
