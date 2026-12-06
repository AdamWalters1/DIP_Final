function J = applyDenoise(I, method)
% APPLYDENOISE  One noise-reduction stage. 'none' returns the input.
    I = double(I);
    switch lower(method)
        case 'none'
            J = I;
        case 'gaussian'
            J = gaussBlur(I);
        case 'median'
            J = medianFilter(I);
        case 'bilateral'
            J = bilateralFilter(I);
        case 'diffusion'
            J = anisotropicDiffusion(I);
        otherwise
            error('Unknown denoise method "%s".', method);
    end
    J = min(255, max(0, J));
end
