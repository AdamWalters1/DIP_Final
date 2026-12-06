function J = agcwd(I, alpha)
% AGCWD  Adaptive gamma correction with weighting distribution.
% Huang, Cheng, and Chiu, IEEE Trans. Image Process., 2013 (proposal ref. [2]).
%   pdf_w(l) = pdf_max * ((pdf - pdf_min) / (pdf_max - pdf_min))^alpha
%   T(l) = l_max * (l/l_max)^(1 - cdf_w(l))
% alpha = 0.5 is the value used in that paper. Level 0 stays 0: MATLAB
% evaluates 0^0 as 1, which would map black to white when the CDF saturates.

    if nargin < 2
        alpha = projectParams().agcwdAlpha;
    end
    bins = round(min(255, max(0, double(I))));
    counts = histcounts(bins(:), -0.5:1:255.5);
    pdf = counts / max(sum(counts), 1);
    pdfMax = max(pdf);
    pdfMin = min(pdf);
    if pdfMax == pdfMin
        pdfW = pdf;
    else
        pdfW = pdfMax * ((pdf - pdfMin) / (pdfMax - pdfMin)) .^ alpha;
    end
    pdfW = pdfW / max(sum(pdfW), eps);
    cdfW = cumsum(pdfW);
    gamma = 1 - cdfW;

    levels = (0:255) / 255;
    T = zeros(1, 256);
    positive = levels > 0;
    T(positive) = 255 * (levels(positive) .^ gamma(positive));
    J = reshape(T(bins + 1), size(I));
end
