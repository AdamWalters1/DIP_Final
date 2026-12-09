function [K, choice] = robustnessProcess(I, method)
    choice = method;
    switch method
        case 'auto'
            [K, info] = autoPipeline(I);
            choice = info.label;
        case {'gamma','histeq','agcwd','clahe'}
            K = applyContrast(I, method);
        case 'median+diffusion'
            K = applyDenoise(applyDenoise(I,'median'),'diffusion');
        case 'diffusion+clahe'
            K = applyContrast(applyDenoise(I,'diffusion'),'clahe');
        case 'clahe+diffusion'
            K = applyDenoise(applyContrast(I,'clahe'),'diffusion');
        case 'median+diffusion+clahe'
            K = applyContrast(applyDenoise(applyDenoise(I,'median'),'diffusion'),'clahe');
        otherwise
            K = applyDenoise(I, method);
    end
end
