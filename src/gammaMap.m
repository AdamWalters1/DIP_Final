function J = gammaMap(I, gamma)
% GAMMAMAP  s = 255 * (r/255)^gamma. gamma < 1 lifts a dim image.
    if nargin < 2
        gamma = projectParams().gamma;
    end
    r = min(1, max(0, double(I) / 255));
    J = 255 * (r .^ gamma);
end
