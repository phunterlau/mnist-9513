# Diffusion math in the compact neural generator

The [compact C generator](../mnist-generate-neural-compact.c#L13-L17) runs diffusion in an eight-dimensional latent space. The requested digit $d$ conditions the denoiser. A shared decoder turns the final latent into a $12 \times 12$ image.

## What the network learns

During training, an encoder maps each MNIST image to a clean latent $\ell_\star$. At signal retention $a \in [0,1]$, the forward noise process gives

$$
\ell_a = \sqrt{a}\,\ell_\star + \sqrt{1-a}\,\epsilon,
\qquad \epsilon \sim \mathcal N(0,I_8).
$$

The denoiser predicts the clean latent from the noisy one, the label, and the signal retention. It has 18 hidden units.

$$
h = \tanh(W_{\mathrm{in}}\ell_a + e_d + a w_{\mathrm{time}} + b_h),
\qquad
\widehat{\ell}_\star = W_{\mathrm{out}}h + b_{\mathrm{out}}.
$$

Training minimizes the mean squared error between $\widehat{\ell}_\star$ and $\ell_\star$, with an auxiliary digit-classification loss on the decoded prediction. The C source embeds the trained denoiser and decoder weights at two-bit precision.

## From the DDIM equation to the C loop

Generation starts with $\ell_{a=0} \sim \mathcal N(0,I_8)$. At each step, use the clean prediction to estimate the noise in the current latent, then reuse that estimate at a cleaner retention $b>a$:

$$
\widehat{\epsilon}
  = \frac{\ell_a-\sqrt a\,\widehat{\ell}_\star}{\sqrt{1-a}},
\qquad
\ell_b
  = \sqrt b\,\widehat{\ell}_\star + \sqrt{1-b}\,\widehat{\epsilon}.
$$

Substituting the first equation into the second gives the update in the C source.

$$
r = \sqrt{\frac{1-b}{1-a}},
\qquad
\ell_b
  = r\,\ell_a + \bigl(\sqrt b-r\sqrt a\bigr)\widehat{\ell}_\star.
$$

For $t=0,\ldots,31$, the loop uses $a=t/32$ and $b=(t+1)/32$. The array named `l` holds the latent, `r` is the coefficient on the current latent, and `z` is the coefficient on the clean prediction:

$$
r = \sqrt{\frac{31-t}{32-t}},
\qquad
z = \sqrt{\frac{t+1}{32}} - r\sqrt{\frac{t}{32}}.
$$

The 32 reverse steps are deterministic once the initial noise is drawn. At $t=31$, $b=1$ and $r=0$, so the last update returns the network's clean prediction. The decoder applies a sigmoid to the pixel logits, and the print loop maps the grayscale levels to ASCII characters.
