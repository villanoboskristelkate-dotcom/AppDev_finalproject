<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#f6f7f2">
  <title>MindMender — small moments of calm</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700&family=Manrope:wght@400;500;600;700;800&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="<?= htmlspecialchars($assetBase ?? '', ENT_QUOTES) ?>/assets/app.css">
</head>
<body data-api-base="<?= htmlspecialchars($basePath ?? '', ENT_QUOTES) ?>/api/v1">
  <header class="topbar">
    <a class="brand" href="#home" aria-label="MindMender home"><span class="brand-mark">m</span><span>mindmender</span></a>
    <nav class="nav-links" aria-label="Main navigation">
      <a href="#practice">Practice</a><a href="#journal">Journal</a><a href="#resources">Calm sounds</a>
    </nav>
    <div class="account-area"><span id="user-label" class="user-label"></span><button id="auth-open" class="button button-dark">Log in</button><button id="logout-button" class="button button-quiet hidden">Log out</button></div>
  </header>
  <main>
    <section class="hero" id="home">
      <div class="hero-copy">
        <p class="eyebrow"><span class="status-dot"></span> YOUR LITTLE PAUSE</p>
        <h1>A softer moment<br>starts <em>right here.</em></h1>
        <p class="hero-text">Small, simple ways to check in with yourself. No pressure to be anywhere other than where you are.</p>
        <div class="hero-actions"><a class="button button-dark" href="#practice">Find a moment <span aria-hidden="true">↘</span></a><span class="gentle-note">A few minutes is enough.</span></div>
      </div>
      <div class="hero-art" aria-label="Abstract illustration of a calm sunrise">
        <div class="sun"></div><div class="hill hill-back"></div><div class="hill hill-front"></div><div class="art-caption">breathe in<br>the now</div><div class="art-star">✳</div>
      </div>
      <div class="hero-index"><span>01</span><span class="index-line"></span><span>MAKE SPACE</span></div>
    </section>

    <section class="section practice-section" id="practice">
      <div class="section-heading"><div><p class="eyebrow">A MOMENT FOR YOU</p><h2>Choose what feels right.</h2></div><p class="section-aside">There’s no wrong place to begin.<br>Follow your own pace.</p></div>
      <div class="feature-grid">
        <article class="feature-card breath-card"><div class="card-top"><span class="card-number">01 / BREATH</span><span class="card-icon">◌</span></div><div class="breath-orb" id="breath-orb"><span id="breath-count">Ready?</span></div><h3 id="breath-title">Box breathing</h3><p id="breath-description">A steady four-count rhythm to help you settle into the present.</p><label class="sound-select-label" for="breathing-select">Practice</label><select id="breathing-select"><option value="">Loading practices…</option></select><button id="breath-start" class="text-action">Start a short practice <span>↗</span></button></article>
        <article class="feature-card affirmation-card"><div class="card-top"><span class="card-number">02 / KIND WORDS</span><span class="card-icon">✳</span></div><div class="quote-mark">“</div><blockquote id="daily-affirmation">You can take this one moment at a time.</blockquote><div class="affirmation-bottom"><span id="affirmation-category">A gentle reminder</span><button id="new-affirmation" class="round-button" aria-label="Show another affirmation">↻</button></div></article>
        <article class="feature-card sound-card" id="resources"><div class="card-top"><span class="card-number">03 / SOUND</span><span class="card-icon">♫</span></div><div class="sound-visual"><span>♫</span><i></i><i></i><i></i><i></i><i></i><span>♫</span></div><h3>A little quiet</h3><p>Choose a calm sound and let it fill the space around you.</p><label class="sound-select-label" for="sound-select">Sound collection</label><select id="sound-select"><option value="">Loading sounds…</option></select><audio id="sound-player" controls class="audio-player"></audio></article>
      </div>
    </section>

    <section class="section journal-section" id="journal">
      <div class="journal-intro"><p class="eyebrow">A PRIVATE CHECK-IN</p><h2>Make room for<br>what’s on your mind.</h2><p>Your journal belongs to your account. Write a little or a lot, and choose the mood that fits today.</p><div class="mood-legend"><span>☀ Great</span><span>● Good</span><span>◐ Okay</span><span>☁ Low</span><span>〰 Stressed</span></div></div>
      <div class="journal-panel"><div id="journal-locked" class="locked-note"><span class="lock-icon">⌑</span><h3>Your space, just for you.</h3><p>Log in or create an account to save a private journal entry and revisit it later.</p><button class="button button-outline" id="journal-login">Log in to continue</button></div>
        <form id="journal-form" class="hidden"><input type="hidden" id="journal-id"><label for="mood">How are you feeling?</label><select id="mood" required><option value="">Choose a mood</option><option value="great">Great</option><option value="good">Good</option><option value="okay">Okay</option><option value="low">Low</option><option value="stressed">Stressed</option></select><label for="entry-date">Date</label><input id="entry-date" type="date" required><label for="entry-text">A few words for yourself</label><textarea id="entry-text" rows="4" maxlength="5000" placeholder="Start wherever you are…" required></textarea><div class="form-footer"><span id="journal-status" role="status"></span><button class="button button-dark" type="submit">Save check-in</button></div></form>
        <div id="journal-list" class="journal-list hidden"><div class="list-title"><h3>Your check-ins</h3><button id="new-entry" class="text-action">+ New entry</button></div><div id="journal-entries"></div></div>
      </div>
    </section>

    <section id="categories" class="section category-section hidden">
      <div class="section-heading"><div><p class="eyebrow">CONTENT ORGANIZATION</p><h2>Manage categories.</h2></div><p class="section-aside">Create and organize breathing,<br>affirmation, and sound categories.</p></div>
      <form id="category-form" class="category-form"><input type="hidden" id="category-id"><label>Name<input id="category-name" maxlength="80" required></label><label>Kind<select id="category-kind" required><option value="breathing">Breathing</option><option value="affirmation">Affirmation</option><option value="sound">Sound</option></select></label><label>Description<input id="category-description" maxlength="255"></label><button class="button button-dark" type="submit">Save category</button><button class="button button-quiet hidden" type="button" id="category-cancel">Cancel</button></form>
      <div id="category-list" class="category-list"></div>
    </section>

    <section class="closing-note"><span class="closing-star">✳</span><p>You don’t have to have it all figured out.<br><strong>Just begin with one breath.</strong></p><span class="closing-signature">WITH CARE, MINDMENDER</span></section>
  </main>
  <footer><a class="brand footer-brand" href="#home"><span class="brand-mark">m</span><span>mindmender</span></a><p>A small companion for everyday wellbeing.</p><span>Made for the in-between moments. <span aria-hidden="true">✳</span></span></footer>

  <dialog id="auth-dialog" class="auth-dialog"><button id="auth-close" class="dialog-close" aria-label="Close">×</button><p class="eyebrow">YOUR ACCOUNT</p><h2 id="auth-title">Welcome back.</h2><div class="auth-tabs"><button class="auth-tab active" data-mode="login">Log in</button><button class="auth-tab" data-mode="register">Create account</button></div><form id="auth-form"><label id="name-wrap" class="hidden">Your name<input id="auth-name" autocomplete="name"></label><label>Email<input id="auth-email" type="email" autocomplete="email" required></label><label>Password<input id="auth-password" type="password" minlength="8" autocomplete="current-password" required></label><p id="auth-error" class="error-text" role="alert"></p><button id="auth-submit" class="button button-dark" type="submit">Log in</button></form><p class="privacy-hint">Journal entries are linked only to your account. Keep your password private.</p></dialog>
  <div id="toast" class="toast" role="status" aria-live="polite"></div>
  <script src="<?= htmlspecialchars($assetBase ?? '', ENT_QUOTES) ?>/assets/app.js" defer></script>
</body>
</html>
