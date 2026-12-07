function experimentRuntime(synth,p,outDir)
    if ~isfolder(outDir), mkdir(outDir); end
    old=rng; cleanup=onCleanup(@() rng(old));
    methods={'none','gamma','histeq','agcwd','clahe','gaussian','median','bilateral','diffusion','auto'};
    conditions={'gaussian15','impulse5','mixed'};
    repeats=5;
    rows=cell(0,7);
    for c=1:numel(conditions)
        for i=1:numel(synth)
            J=robustnessDegrade(synth(i).image,conditions{c},900000+100*c+i);
            for m=1:numel(methods)
                K=robustnessProcess(J,methods{m}); cannyEdges(K,p.cannySigma);
            end
            rng(910000+100*c+i,'twister');
            for t=1:repeats
                order=randperm(numel(methods));
                for m=order
                    timer=tic; K=robustnessProcess(J,methods{m}); pre=toc(timer);
                    timer=tic; E=cannyEdges(K,p.cannySigma); edgeTime=toc(timer);
                    rows(end+1,:)={synth(i).name,conditions{c},t,methods{m},1000*pre,1000*edgeTime,1000*(pre+edgeTime)};
                end
            end
        end
    end
    T=cell2table(rows,'VariableNames',{'Image','Condition','Trial','Method','PreprocessMs','CannyMs','TotalMs'});
    writetable(T,fullfile(outDir,'exp9_runtime_metrics.csv'));
    G=groupsummary(T,{'Condition','Method'},{'mean','std','median'},{'PreprocessMs','CannyMs','TotalMs'});
    writetable(G,fullfile(outDir,'exp9_runtime_summary.csv'));
    A=zeros(numel(methods),2);
    for m=1:numel(methods)
        idx=strcmp(T.Method,methods{m});
        A(m,:)=[mean(T.PreprocessMs(idx)),mean(T.CannyMs(idx))];
    end
    fig=figure('Visible','off','Color','w','Position',[100 100 850 500]);
    bar(A,'stacked'); set(gca,'XTick',1:numel(methods),'XTickLabel',methods);
    xtickangle(30); ylabel('Mean runtime (ms)'); grid on;
    legend({'Preprocessing','Canny'},'Location','northwest'); title('Runtime on synthetic images');
    exportgraphics(fig,fullfile(outDir,'exp9_runtime.png'),'Resolution',300); close(fig);
    fid=fopen(fullfile(outDir,'exp9_runtime_environment.txt'),'w');
    if fid>=0
        fprintf(fid,'MATLAB: %s\nPlatform: %s\nImage size: %d x %d\n',version,computer,size(synth(1).image,1),size(synth(1).image,2));
        if ismac || isunix
            if ismac, [~,cpu]=system('sysctl -n machdep.cpu.brand_string'); else, [~,cpu]=system('uname -m'); end
            fprintf(fid,'CPU: %s\n',strtrim(cpu));
        end
        fclose(fid);
    end
    fprintf('Experiment 9 complete. %d timing measurements.\n',height(T));
end
