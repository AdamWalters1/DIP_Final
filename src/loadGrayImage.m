function I = loadGrayImage(path)
% LOADGRAYIMAGE  Read an image as double gray levels in 0..255.
% Indexed images are expanded with the stored colormap. This install has
% no Image Processing Toolbox, so ind2rgb is not used.
    [X, map] = imread(path);
    if ~isempty(map)
        idx = double(X) + 1;
        rgb = zeros(size(X, 1), size(X, 2), 3);
        for c = 1:size(map, 2)
            channel = map(:, c);
            rgb(:, :, c) = channel(idx);
        end
        X = rgb;
    end
    X = double(X);
    if ndims(X) == 3 && size(X, 3) >= 3
        peak = max(X(:));
        if peak <= 1
            scale = 255;
        elseif peak > 255
            scale = 255 / peak;
        else
            scale = 1;
        end
        I = scale * (0.2989 * X(:, :, 1) + 0.5870 * X(:, :, 2) + 0.1140 * X(:, :, 3));
    else
        I = X(:, :, 1);
        peak = max(I(:));
        if peak <= 1
            I = 255 * I;
        elseif peak > 255
            I = 255 * I / peak;
        end
    end
end
