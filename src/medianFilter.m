function J = medianFilter(I, window)
% MEDIANFILTER  Odd-window median with replicate borders.
    if nargin < 2
        window = projectParams().medianWindow;
    end
    if mod(window, 2) == 0
        error('Median window must be odd.');
    end
    I = double(I);
    r = floor(window / 2);
    P = replicatePad(I, r, r);
    [h, w] = size(I);
    stack = zeros(h, w, window * window);
    k = 0;
    for dy = -r:r
        for dx = -r:r
            k = k + 1;
            stack(:, :, k) = P((r + 1 + dy):(r + h + dy), (r + 1 + dx):(r + w + dx));
        end
    end
    J = median(stack, 3);
end
