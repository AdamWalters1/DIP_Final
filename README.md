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

5. **Statistical robustness** across nine Gaussian noise levels (sigma 0 to 50) and seven impulse noise densities (0% to 20%). Four synthetic charts, ten trials per condition, and six preprocessing methods including the automatic pipeline. The error bars show one standard deviation across images and trials.
6. **Combined degradation** under uneven illumination, mixed Gaussian and impulse noise, spatially varying noise, uneven illumination with mixed noise, and dark images with noise. Four charts, five trials and 14 preprocessing approaches.
7. **Parameter sensitivity** of anisotropic diffusion (iterations and conduction coefficient) and bilateral filtering (spatial and range sigma) at Gaussian noise sigma 15 and 30. The original parameter settings are included. Best tested settings are not independently validated optima.
8. **Natural image generalization** on six additional images, eight degradation conditions and 12 preprocessing approaches. Clean and uneven illumination conditions use one trial; the other conditions use three trials. Reference edges are obtained from clean Canny outputs.
9. **Computational performance** of ten approaches under Gaussian, impulse and mixed noise. Five repeated timings per image and condition, with warmup and randomized method order. Preprocessing, Canny and total times are recorded separately.

Canny's sigma and threshold rule are frozen for every arm. Parameters live in `src/projectParams.m`.

## Output

`run_experiments` runs all nine experiments. The original outputs are preserved in `results/metrics.csv` and `results/summary.txt` for Experiments 1 through 4. Experiments 5 through 9 write separate metrics and summary CSV files and PNG figures in the same `results/` directory:

| Experiment | Output prefix | Records with included images |
| --- | --- | ---: |
| 1 to 4 | Original metrics and summary | 420 |
| 5 | `exp5_` | 3840 |
| 6 | `exp6_` | 1400 |
| 7 | `exp7_` | 768 |
| 8 | `exp8_` | 1440 |
| 9 | `exp9_` | 600 |

The full study produces 7868 edge detection evaluation records and 600 timing records. Runtime results depend on the machine and MATLAB version; `exp9_runtime_environment.txt` records the environment. Noise trials use controlled seeds. Keep the full folder structure when running the project.

## Photographs

`data/real/cameraman.png` is included. Any extra png, tif, or jpg dropped in `data/real/` is picked up on the next run. Those scores are labeled `exp4_real` and are agreement, not accuracy.

Experiment 8 uses `data/robustness_real/`, separate from `data/real/` so that Experiment 4 is unchanged. The six included samples are brick, clock, coins, gravel, moon and page from the [scikit-image sample dataset](https://scikit-image.org/docs/stable/api/skimage.data.html), resized to a maximum dimension of 256 pixels while preserving aspect ratio. Consult the individual dataset entries for attribution and redistribution terms before publishing the images.
