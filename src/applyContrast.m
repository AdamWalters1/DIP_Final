function J = applyContrast(I, method)
% APPLYCONTRAST  One contrast stage. 'none' returns the input unchanged.
    I = double(I);
    switch lower(method)
        case 'none'
            J = I;
        case 'gamma'
            J = gammaMap(I);
        case 'histeq'
            J = histEqualize(I);
        case 'agcwd'
            J = agcwd(I);
        case 'clahe'
            J = claheImage(I);
        otherwise
            error('Unknown contrast method "%s".', method);
    end
    J = min(255, max(0, J));
end
