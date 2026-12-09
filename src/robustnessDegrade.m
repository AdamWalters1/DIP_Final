function J = robustnessDegrade(I, condition, seed)
    old = rng;
    cleanup = onCleanup(@() rng(old));
    rng(seed,'twister');
    I = double(I);
    [h,w] = size(I);
    [X,Y] = meshgrid(linspace(0,1,w),linspace(0,1,h));
    illumination = 0.25 + 0.75*X;
    switch condition
        case 'clean'
            J = I;
        case 'gaussian15'
            J = I + 15*randn(h,w);
        case 'impulse5'
            J = impulse(I,0.05);
        case 'uneven'
            J = I.*illumination;
        case 'mixed'
            J = impulse(I + 15*randn(h,w),0.05);
        case 'spatial'
            J = I + (5+25*Y).*randn(h,w);
        case 'uneven_mixed'
            J = impulse(I.*illumination + 15*randn(h,w),0.05);
        case 'dark_noisy'
            J = 0.30*I + 20*randn(h,w);
        otherwise
            error('Unknown degradation: %s',condition);
    end
    J = min(255,max(0,J));
end

function J = impulse(J,density)
    n = round(density*numel(J));
    idx = randperm(numel(J),n);
    k = floor(n/2);
    J(idx(1:k)) = 0;
    J(idx(k+1:end)) = 255;
end
