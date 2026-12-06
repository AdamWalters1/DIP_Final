function J = anisotropicDiffusion(I, niter, kappa, lambda)
% ANISOTROPICDIFFUSION  Perona-Malik, exponential conduction.
% c = exp(-(grad/kappa)^2). Gradients above kappa are barely smoothed.
% lambda <= 0.25 keeps the four-neighbor scheme stable. Border flux is 0.
    if nargin < 2
        p = projectParams();
        niter = p.diffusionIters;
        kappa = p.diffusionKappa;
        lambda = p.diffusionLambda;
    end
    J = double(I);
    for t = 1:niter %#ok<NASGU>
        nN = zeros(size(J));
        nS = nN;
        nE = nN;
        nW = nN;
        nN(2:end, :) = J(1:end-1, :) - J(2:end, :);
        nS(1:end-1, :) = J(2:end, :) - J(1:end-1, :);
        nW(:, 2:end) = J(:, 1:end-1) - J(:, 2:end);
        nE(:, 1:end-1) = J(:, 2:end) - J(:, 1:end-1);
        J = J + lambda * ( ...
            exp(-(nN / kappa) .^ 2) .* nN + exp(-(nS / kappa) .^ 2) .* nS + ...
            exp(-(nE / kappa) .^ 2) .* nE + exp(-(nW / kappa) .^ 2) .* nW);
    end
end
