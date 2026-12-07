function experimentSensitivity(synth,p,outDir)
    if ~isfolder(outDir), mkdir(outDir); end
    old = rng; cleanup = onCleanup(@() rng(old));
    sigmas = [15 30];
    iterations = unique([5 12 20 30 p.diffusionIters]);
    kappas = unique([10 20 30 40 50 p.diffusionKappa]);
    spatial = unique([1 2 3 p.bilateralSpatial]);
    ranges = unique([10 25 40 55 p.bilateralRange]);
    trials = 3;
    rows = cell(0,10);
    for s = 1:numel(sigmas)
        D = zeros(numel(iterations),numel(kappas),numel(synth),trials);
        B = zeros(numel(spatial),numel(ranges),numel(synth),trials);
        fprintf('Sensitivity: Gaussian sigma %g\n',sigmas(s));
        for i = 1:numel(synth)
            I = double(synth(i).image);
            for t = 1:trials
                seed = 700000+1000*s+100*i+t;
                rng(seed,'twister');
                J = min(255,max(0,I+sigmas(s)*randn(size(I))));
                for a = 1:numel(iterations)
                    for b = 1:numel(kappas)
                        K = anisotropicDiffusion(J,iterations(a),kappas(b),p.diffusionLambda);
                        M = edgeMetrics(cannyEdges(K,p.cannySigma),synth(i).gt,p);
                        D(a,b,i,t)=M.f1;
                        rows(end+1,:)={synth(i).name,sigmas(s),t,seed,'diffusion',iterations(a),kappas(b),M.precision,M.recall,M.f1};
                    end
                end
                for a = 1:numel(spatial)
                    for b = 1:numel(ranges)
                        K = bilateralFilter(J,spatial(a),ranges(b));
                        M = edgeMetrics(cannyEdges(K,p.cannySigma),synth(i).gt,p);
                        B(a,b,i,t)=M.f1;
                        rows(end+1,:)={synth(i).name,sigmas(s),t,seed,'bilateral',spatial(a),ranges(b),M.precision,M.recall,M.f1};
                    end
                end
            end
        end
        drawMap(D,iterations,kappas,'Iterations','Conduction coefficient','Diffusion',sigmas(s),outDir);
        drawMap(B,spatial,ranges,'Spatial sigma','Intensity sigma','Bilateral',sigmas(s),outDir);
    end
    T = cell2table(rows,'VariableNames',{'Image','NoiseSigma','Trial','Seed','Method','Parameter1','Parameter2','Precision','Recall','F1'});
    writetable(T,fullfile(outDir,'exp7_sensitivity_metrics.csv'));
    G = groupsummary(T,{'NoiseSigma','Method','Parameter1','Parameter2'},{'mean','std'},{'Precision','Recall','F1'});
    writetable(G,fullfile(outDir,'exp7_sensitivity_summary.csv'));
    fprintf('Experiment 7 complete. %d evaluations.\n',height(T));
end

function drawMap(S,y,x,yl,xl,method,sigma,outDir)
    A = mean(reshape(S,numel(y),numel(x),[]),3);
    fig = figure('Visible','off','Color','w','Position',[100 100 650 480]);
    imagesc(A,[0 1]); colorbar; colormap(parula);
    set(gca,'XTick',1:numel(x),'XTickLabel',x,'YTick',1:numel(y),'YTickLabel',y);
    xlabel(xl); ylabel(yl); title(sprintf('%s: Gaussian noise sigma %g',method,sigma));
    for a=1:numel(y)
        for b=1:numel(x)
            color='k'; if A(a,b)<0.45, color='w'; end
            text(b,a,sprintf('%.3f',A(a,b)),'HorizontalAlignment','center','Color',color);
        end
    end
    exportgraphics(fig,fullfile(outDir,sprintf('exp7_%s_sigma%d.png',lower(method),sigma)),'Resolution',300); close(fig);
end
