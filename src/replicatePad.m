function P = replicatePad(I, py, px)
% REPLICATEPAD  Pad by repeating the border. py and px are in pixels.
    [m, n] = size(I);
    rows = [ones(1, py), 1:m, m * ones(1, py)];
    cols = [ones(1, px), 1:n, n * ones(1, px)];
    P = I(rows, cols);
end
