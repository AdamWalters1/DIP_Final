# Effect of image enhancement and noise reduction on edge detection

ECE 4580 final project, Shlok Daftari and Adam Walters.

The question from the proposal is unchanged: how contrast enhancement and noise reduction change Canny, including the order of the two operations. Fixed gamma, histogram equalization, a Gaussian, and a median are the baseline from class. The comparison adds AGCWD (Huang, Cheng, and Chiu, 2013), CLAHE, bilateral filtering, and anisotropic diffusion. A short pipeline picks among them without being told the degradation: a median for salt-and-pepper noise, and anisotropic diffusion for Gaussian noise. Contrast runs only when the noise has been removed or was never there. Stretching a Gaussian residual creates false edges. Experiment 3 compares that combination in both orders anyway.

Synthetic charts have known geometric boundaries, so precision, recall, and F1 are accuracy. On a photograph, the same numbers are only agreement with Canny run on the untouched photo.

## Run

From this folder, in MATLAB:

```matlab
run_experiments
```

Or from a shell:

```text
matlab -batch "run_experiments"
```

`run_experiments('check')` only checks the filters, the clean-image detector, and the pipeline's noise and contrast choices. No Image Processing Toolbox is required.

## What is measured

1. **Contrast only** on clean, dim, and low-contrast charts. Methods: none, gamma 0.6, histogram equalization, AGCWD, CLAHE.
2. **Denoise only** under Gaussian noise (sigma 5, 15, 30) and salt-and-pepper noise (1%, 5%, 10%). Methods: none, Gaussian, median, bilateral, diffusion. A side comparison checks that a Gaussian prefilter is the same operation as raising Canny's sigma.
3. **Order** on dim or low-contrast images with Gaussian noise of sigma 5, and on dim images with 5% impulse noise. Histogram equalization paired with the classical filter, against AGCWD or CLAHE paired with diffusion or a median. Both orders. Sigma 15 after the dimming scale leaves every method below the noise.
4. **Pipeline** against the proposal's four conditions: no preprocessing, histogram equalization, the matching classical denoiser, and that denoiser followed by histogram equalization. The pipeline is not given the degradation name.

Canny's sigma and threshold rule are frozen for every arm. Parameters live in `src/projectParams.m`.

## Output

`results/metrics.csv` is every score. `results/summary.txt` is the mean table. The png files are the edge maps and the F1 charts.

## Photographs

`data/real/cameraman.png` is included. Any extra png, tif, or jpg dropped in `data/real/` is picked up on the next run. Those scores are labeled `exp4_real` and are agreement, not accuracy.
