function J = applySteps(I, kinds, names)
% APPLYSTEPS  Run contrast and denoise stages in the given order.
% kinds{k} is 'contrast' or 'denoise'. names{k} is the method name.
    J = double(I);
    for k = 1:numel(kinds)
        switch lower(kinds{k})
            case 'contrast'
                J = applyContrast(J, names{k});
            case 'denoise'
                J = applyDenoise(J, names{k});
            otherwise
                error('Unknown step kind "%s".', kinds{k});
        end
    end
end
