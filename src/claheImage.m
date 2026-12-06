function J = claheImage(I, nTilesY, nTilesX, clipLimit)
% CLAHEIMAGE  Contrast-limited adaptive histogram equalization.
% Each tile's histogram is clipped and the excess is spread across bins,
% then the four surrounding tile maps are bilinearly interpolated.
% clipLimit is the fraction of the tile population a single bin may hold
% (MATLAB adapthisteq's default is 0.01). A constant tile stays constant:
% an unclipped CDF would send that gray level to 255.

    if nargin < 2
        p = projectParams();
        nTilesY = p.claheTiles(1);
        nTilesX = p.claheTiles(2);
        clipLimit = p.claheClip;
    end
    I = min(255, max(0, double(I)));
    [h, w] = size(I);
    nTilesY = min(nTilesY, h);
    nTilesX = min(nTilesX, w);

    rowEdges = round(linspace(0, h, nTilesY + 1));
    colEdges = round(linspace(0, w, nTilesX + 1));
    lut = zeros(256, nTilesY, nTilesX);
    cy = zeros(nTilesY, 1);
    cx = zeros(nTilesX, 1);
    for ty = 1:nTilesY
        r1 = rowEdges(ty) + 1;
        r2 = rowEdges(ty + 1);
        cy(ty) = (r1 + r2) / 2;
        for tx = 1:nTilesX
            c1 = colEdges(tx) + 1;
            c2 = colEdges(tx + 1);
            cx(tx) = (c1 + c2) / 2;
            lut(:, ty, tx) = claheLut(I(r1:r2, c1:c2), clipLimit);
        end
    end

    bins = round(I) + 1;
    [iy1, iy2, wy] = bracketCenters(cy, h);
    [ix1, ix2, wx] = bracketCenters(cx, w);
    [WY, WX] = ndgrid(wy, wx);
    [IY1, IX1] = ndgrid(iy1, ix1);
    [IY2, IX2] = ndgrid(iy2, ix2);

    v11 = lut(sub2ind(size(lut), bins, IY1, IX1));
    v21 = lut(sub2ind(size(lut), bins, IY2, IX1));
    v12 = lut(sub2ind(size(lut), bins, IY1, IX2));
    v22 = lut(sub2ind(size(lut), bins, IY2, IX2));
    J = (1 - WY) .* (1 - WX) .* v11 + WY .* (1 - WX) .* v21 + ...
        (1 - WY) .* WX .* v12 + WY .* WX .* v22;
end

function map = claheLut(tile, clipLimit)
    bins = round(min(255, max(0, tile)));
    counts = histcounts(bins(:), -0.5:1:255.5);
    counts = counts(:);
    limit = max(1, clipLimit * numel(tile));
    counts = clipHistogram(counts, limit);
    cdf = cumsum(counts);
    if cdf(end) <= 0
        map = (0:255)';
        return;
    end
    map = (cdf / cdf(end)) * 255;
end

function counts = clipHistogram(counts, limit)
    excess = sum(max(0, counts - limit));
    counts = min(counts, limit);
    nBins = numel(counts);
    for pass = 1:6 %#ok<NASGU>
        if excess <= 1e-9
            return;
        end
        room = max(0, limit - counts);
        free = room > 0;
        if ~any(free)
            break;
        end
        share = excess / nnz(free);
        add = zeros(size(counts));
        add(free) = min(room(free), share);
        counts = counts + add;
        excess = excess - sum(add);
        if sum(add) <= 1e-9
            break;
        end
    end
    if excess > 0
        counts = counts + excess / nBins;
    end
end

function [i1, i2, w] = bracketCenters(centers, n)
% Index of the tile-center pair that surrounds each row or column.
% Pixels outside the outer centers use the nearest tile only.
    pos = (1:n)';
    i1 = ones(n, 1);
    for k = 1:numel(centers)
        i1(pos >= centers(k)) = k;
    end
    i2 = i1;
    mid = pos >= centers(1) & pos < centers(end);
    i2(mid) = i1(mid) + 1;
    w = zeros(n, 1);
    w(mid) = (pos(mid) - centers(i1(mid))) ./ ...
        (centers(i2(mid)) - centers(i1(mid)));
end
