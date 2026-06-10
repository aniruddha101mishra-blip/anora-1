# ANORA — Luxury Fragrances

A luxury niche fragrance brand website built with vanilla HTML, CSS, and JavaScript.

## Deploy on GitHub Pages

1. Push this repo to GitHub
2. Go to **Settings → Pages**
3. Set Source to **Deploy from a branch**
4. Select **main** branch, **/ (root)** folder
5. Click Save — your site will be live at `https://<username>.github.io/<repo-name>/`

## Structure

```
/
├── index.html          # Main site
├── style.css           # Main styles
├── script.js           # Main interactions
├── cart.js / cart.css  # Cart drawer
├── chatbot.js / chatbot.css  # Jus fragrance assistant
├── checkout.html/js/css
├── admin.html/js/css
├── collections/        # Product images
├── artofmaking/        # Brand images
└── videos/             # Background videos
```

## Notes

- Videos and images are tracked as binary via `.gitattributes` (no line-ending corruption)
- Firebase config (`firebase-config.js`) requires your own project credentials
- Newsletter / lead form uses [Formspree](https://formspree.io) — activate your endpoint first
