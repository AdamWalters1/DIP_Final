function synth = makeSynthetic()
% MAKESYNTHETIC  Four flat-region charts whose boundaries are known exactly.
% Ground truth is every pixel that touches a different gray level. Canny
% keeps one pixel on a step, and the 1-pixel score tolerance covers that.
% Every feature is inset from the border so the detector's border clear
% does not delete the object being scored.
%
%   steps   vertical bands, several contrasts
%   square  one bright square (corners and both orientations)
%   lines   bars of width 1, 2, and 4
%   circles a strong disk and a weak disk

    synth = struct('name', {}, 'image', {}, 'gt', {});
    synth(end + 1) = pack('steps', makeSteps()); %#ok<AGROW>
    synth(end + 1) = pack('square', makeSquare()); %#ok<AGROW>
    synth(end + 1) = pack('lines', makeLines()); %#ok<AGROW>
    synth(end + 1) = pack('circles', makeCircles()); %#ok<AGROW>
end

function s = pack(name, image)
    s.name = name;
    s.image = image;
    s.gt = intensityBoundary(image);
end

function I = makeSteps()
    % Neighboring bands differ by 25, 55, 70, and 60 gray levels.
    I = 30 * ones(256, 256);
    I(:, 48:95) = 55;
    I(:, 96:143) = 110;
    I(:, 144:191) = 180;
    I(:, 192:256) = 240;
end

function I = makeSquare()
    I = 40 * ones(256, 256);
    I(70:190, 70:190) = 200;
end

function I = makeLines()
    I = 40 * ones(256, 256);
    value = 220;
    I(48, 30:120) = value;
    I(96:97, 30:120) = value;
    I(150:153, 30:120) = value;
    I(30:220, 170) = value;
    I(30:220, 200:201) = value;
    I(30:220, 230:233) = value;
end

function I = makeCircles()
    I = 40 * ones(256, 256);
    [X, Y] = meshgrid(1:256, 1:256);
    strong = (X - 100) .^ 2 + (Y - 128) .^ 2 <= 48 ^ 2;
    weak = (X - 190) .^ 2 + (Y - 128) .^ 2 <= 36 ^ 2;
    I(strong) = 210;
    I(weak) = 85;
end

function gt = intensityBoundary(I)
    gt = false(size(I));
    gt(:, 1:end-1) = gt(:, 1:end-1) | (I(:, 1:end-1) ~= I(:, 2:end));
    gt(:, 2:end) = gt(:, 2:end) | (I(:, 2:end) ~= I(:, 1:end-1));
    gt(1:end-1, :) = gt(1:end-1, :) | (I(1:end-1, :) ~= I(2:end, :));
    gt(2:end, :) = gt(2:end, :) | (I(2:end, :) ~= I(1:end-1, :));
end
