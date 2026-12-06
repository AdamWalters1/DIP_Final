function J = histEqualize(I)
% HISTEQUALIZE  Global histogram equalization on 256 gray levels.
    bins = round(min(255, max(0, double(I))));
    counts = histcounts(bins(:), -0.5:1:255.5);
    cdf = cumsum(counts);
    if cdf(end) == 0
        J = double(bins);
        return;
    end
    map = (cdf / cdf(end)) * 255;
    J = reshape(map(bins + 1), size(I));
end
