function J = degradeImage(I, kind, level, seedKey)
% DEGRADEIMAGE  Controlled dimming, contrast compression, and noise.
% Noise is added after the intensity change, which is the low-light order:
% the signal shrinks, then sensor noise of a fixed size is added.
% seedKey (usually the image name) makes each noisy copy reproducible
% without coupling the draw to the order of the experiment loops.

    if nargin < 3 || isempty(level)
        level = 0;
    end
    if nargin < 4
        seedKey = 'image';
    end
    p = projectParams();
    I = double(I);
    switch lower(kind)
        case 'clean'
            J = I;
        case 'dim'
            J = p.dimScale * I;
        case 'lowcontrast'
            J = p.lowLo + (p.lowHi - p.lowLo) * (I / 255);
        case 'gaussian'
            J = I + level * randnSeeded(size(I), seedKey, kind, level);
        case 'impulse'
            J = impulseNoise(I, level, seedKey, kind);
        case 'dim_gaussian'
            J = p.dimScale * I + level * randnSeeded(size(I), seedKey, kind, level);
        case 'dim_impulse'
            J = impulseNoise(p.dimScale * I, level, seedKey, kind);
        case 'low_gaussian'
            base = p.lowLo + (p.lowHi - p.lowLo) * (I / 255);
            J = base + level * randnSeeded(size(I), seedKey, kind, level);
        otherwise
            error('Unknown degradation "%s".', kind);
    end
    J = min(255, max(0, J));
end

function R = randnSeeded(sz, seedKey, kind, level)
    rng(noiseSeed(seedKey, kind, level), 'twister');
    R = randn(sz);
end

function J = impulseNoise(I, fraction, seedKey, kind)
    rng(noiseSeed(seedKey, kind, fraction), 'twister');
    J = I;
    n = numel(J);
    nFlip = max(1, round(fraction * n));
    pick = randperm(n, nFlip);
    nSalt = floor(numel(pick) / 2);
    J(pick(1:nSalt)) = 0;
    J(pick(nSalt + 1:end)) = 255;
end

function s = noiseSeed(seedKey, kind, level)
    text = sprintf('%s|%s|%.6f', seedKey, kind, level);
    s = mod(sum(double(text)) * 997, 2^31 - 1);
    if s < 1
        s = 1;
    end
end
