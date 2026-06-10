# ANORA — Fix Videos & Images on GitHub Pages

## The Problem
GitHub Pages can only serve files that are **committed inside your git repo**.
Videos and images that exist on your computer but were never committed won't show.

---

## The Fix — Upload to Cloudinary (Free, 5 minutes)

### Step 1 — Create free Cloudinary account
Go to https://cloudinary.com/users/register_free and sign up.

### Step 2 — Upload your files
1. Log in → click **Media Library**
2. Click **Upload** → drag these 3 files:
   - `videos/anora.mp4`
   - `videos/anora-1.mp4`
   - `collections/anora-1.jpeg`
3. After each upload, click the file → copy the **URL** shown

### Step 3 — Paste URLs into assets.js
Open `assets.js` and replace:

```js
const ANORA_ASSETS = {
  heroVideo:      'PASTE_YOUR_CLOUDINARY_URL_FOR_anora.mp4_HERE',
  heritageVideo:  'PASTE_YOUR_CLOUDINARY_URL_FOR_anora-1.mp4_HERE',
  productCaruImg: 'PASTE_YOUR_CLOUDINARY_URL_FOR_anora-1.jpeg_HERE',
};
```

Example URLs look like:
```
https://res.cloudinary.com/dxxxxxx/video/upload/v1234567890/anora.mp4
https://res.cloudinary.com/dxxxxxx/image/upload/v1234567890/anora-1.jpg
```

### Step 4 — Push to GitHub
```bash
git add assets.js
git commit -m "fix: use Cloudinary URLs for video and product image"
git push origin main
```

That's it. Videos and images will now load on GitHub Pages from Cloudinary's CDN.

---

## Push ALL files to GitHub (first time)

```bash
git init
git add .
git commit -m "Initial commit — ANORA site"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/anora.git
git push -u origin main
```

## Enable GitHub Pages
Settings → Pages → Source: main / root → Save
Live at: `https://YOUR_USERNAME.github.io/anora/`
