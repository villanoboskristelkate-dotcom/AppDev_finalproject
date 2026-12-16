(() => {
  const apiBase = document.body.dataset.apiBase;
  const tokenKey = 'mindmender_api_token';
  let token = sessionStorage.getItem(tokenKey) || '';
  let authMode = 'login';
  let breathTimer = null;
  let breathExercises = [];
  let selectedBreath = null;
  let toastTimer = null;
  const $ = (selector) => document.querySelector(selector);
  const toast = (message) => {
    const el = $('#toast');
    el.textContent = message;
    el.classList.add('visible');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('visible'), 2600);
  };
  const request = async (path, options = {}) => {
    const headers = { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(options.headers || {}) };
    const response = await fetch(`${apiBase}${path}`, { ...options, headers });
    const payload = await response.json().catch(() => ({ success: false, message: 'The server returned an invalid response.' }));
    if (!response.ok || !payload.success) {
      if (response.status === 401 && token) setSignedIn(null);
      throw new Error(payload.message || 'Something went wrong.');
    }
    return payload.data;
  };
  const setSignedIn = (user) => {
    $('#user-label').textContent = user ? `Hi, ${user.name.split(' ')[0]}` : '';
    $('#auth-open').classList.toggle('hidden', Boolean(user));
    $('#logout-button').classList.toggle('hidden', !user);
    $('#journal-locked').classList.toggle('hidden', Boolean(user));
    $('#journal-form').classList.toggle('hidden', !user);
    $('#journal-list').classList.toggle('hidden', !user);
    $('#categories').classList.toggle('hidden', !user);
    if (!user) {
      token = '';
      sessionStorage.removeItem(tokenKey);
    } else {
      loadJournal();
      loadCategories();
    }
  };
  const openAuth = () => $('#auth-dialog').showModal();
  const setAuthMode = (mode) => {
    authMode = mode;
    document.querySelectorAll('.auth-tab').forEach((tab) => tab.classList.toggle('active', tab.dataset.mode === mode));
    $('#auth-title').textContent = mode === 'login' ? 'Welcome back.' : 'A little space for you.';
    $('#auth-submit').textContent = mode === 'login' ? 'Log in' : 'Create my account';
    $('#name-wrap').classList.toggle('hidden', mode === 'login');
    $('#auth-name').required = mode === 'register';
    $('#auth-password').autocomplete = mode === 'login' ? 'current-password' : 'new-password';
    $('#auth-error').textContent = '';
  };
  const dateToday = () => new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10);
  const escapeHtml = (value) => String(value ?? '').replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);

  $('#auth-open').addEventListener('click', openAuth);
  $('#journal-login').addEventListener('click', openAuth);
  $('#auth-close').addEventListener('click', () => $('#auth-dialog').close());
  document.querySelectorAll('.auth-tab').forEach((tab) => tab.addEventListener('click', () => setAuthMode(tab.dataset.mode)));
  $('#auth-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    $('#auth-error').textContent = '';
    const body = { email: $('#auth-email').value, password: $('#auth-password').value };
    if (authMode === 'register') body.name = $('#auth-name').value;
    try {
      const result = await request(`/auth/${authMode === 'login' ? 'login' : 'register'}`, { method: 'POST', body: JSON.stringify(body) });
      token = result.token;
      sessionStorage.setItem(tokenKey, token);
      setSignedIn(result.user);
      $('#auth-dialog').close();
      $('#auth-form').reset();
      toast(authMode === 'login' ? 'Welcome back.' : 'Your account is ready.');
    } catch (error) {
      $('#auth-error').textContent = error.message;
    }
  });
  $('#logout-button').addEventListener('click', async () => {
    try { await request('/auth/logout', { method: 'POST', body: '{}' }); } catch (_) { /* Clear the local session even if offline. */ }
    setSignedIn(null);
    toast('You are logged out.');
  });

  const loadAffirmation = async () => {
    try {
      const item = await request('/affirmations/daily');
      $('#daily-affirmation').textContent = item.text;
    } catch (_) { $('#daily-affirmation').textContent = 'Take a gentle moment for yourself today.'; }
  };
  $('#new-affirmation').addEventListener('click', loadAffirmation);
  const loadSounds = async () => {
    const select = $('#sound-select');
    try {
      const sounds = await request('/sounds');
      select.innerHTML = '<option value="">Choose a sound</option>';
      sounds.forEach((sound) => {
        const option = document.createElement('option');
        option.value = sound.audio_url;
        option.textContent = sound.title;
        select.append(option);
      });
      if (!sounds.length) select.innerHTML = '<option value="">No sounds added yet</option>';
    } catch (_) { select.innerHTML = '<option value="">Sounds are unavailable</option>'; }
  };
  const loadBreathing = async () => {
    const select = $('#breathing-select');
    try {
      breathExercises = await request('/breathing');
      select.innerHTML = '';
      breathExercises.forEach((exercise) => {
        const option = document.createElement('option');
        option.value = String(exercise.id);
        option.textContent = exercise.title;
        select.append(option);
      });
      if (!breathExercises.length) {
        select.innerHTML = '<option value="">No practices added yet</option>';
        return;
      }
      selectedBreath = breathExercises[0];
      select.value = String(selectedBreath.id);
      updateBreathDetails();
    } catch (_) {
      select.innerHTML = '<option value="">Practices are unavailable</option>';
    }
  };
  const updateBreathDetails = () => {
    if (!selectedBreath) return;
    $('#breath-title').textContent = selectedBreath.title;
    $('#breath-description').textContent = selectedBreath.description || 'A gentle breathing practice. Stop if you feel uncomfortable.';
  };
  $('#breathing-select').addEventListener('change', () => {
    if (breathTimer) {
      clearInterval(breathTimer);
      breathTimer = null;
      $('#breath-orb').classList.remove('active');
      $('#breath-count').textContent = 'Ready?';
      $('#breath-start').textContent = 'Start a short practice ↗';
    }
    selectedBreath = breathExercises.find((item) => String(item.id) === $('#breathing-select').value) || null;
    updateBreathDetails();
  });
  $('#sound-select').addEventListener('change', () => {
    const player = $('#sound-player');
    player.pause();
    if ($('#sound-select').value) {
      player.src = $('#sound-select').value;
      player.play().catch(() => toast('Press play to start this sound.'));
    } else {
      player.removeAttribute('src');
      player.load();
    }
  });

  $('#breath-start').addEventListener('click', () => {
    if (breathTimer) {
      clearInterval(breathTimer);
      breathTimer = null;
      $('#breath-orb').classList.remove('active');
      $('#breath-count').textContent = 'Ready?';
      $('#breath-start').textContent = 'Start a short practice ↗';
      return;
    }
    if (!selectedBreath) return toast('There are no breathing practices available yet.');
    const phases = [
      { name: 'Breathe in', seconds: Number(selectedBreath.inhale_seconds) },
      { name: 'Hold', seconds: Number(selectedBreath.hold_seconds) },
      { name: 'Breathe out', seconds: Number(selectedBreath.exhale_seconds) },
      { name: 'Hold', seconds: Number(selectedBreath.hold_seconds) },
    ].filter((phase) => phase.seconds > 0);
    let phase = 0;
    let remaining = phases[0]?.seconds || 0;
    let rounds = 0;
    const tick = () => {
      const current = phases[phase];
      $('#breath-orb').classList.toggle('active', current.name === 'Breathe in');
      $('#breath-count').textContent = `${current.name} · ${remaining}`;
      if (remaining <= 1) {
        phase = (phase + 1) % phases.length;
        if (phase === 0 && ++rounds >= Number(selectedBreath.rounds || 4)) {
          clearInterval(breathTimer);
          breathTimer = null;
          $('#breath-orb').classList.remove('active');
          $('#breath-count').textContent = 'Well done';
          $('#breath-start').textContent = 'Start again ↗';
          return;
        }
        remaining = phases[phase].seconds;
      } else {
        remaining -= 1;
      }
    };
    $('#breath-start').textContent = 'Finish practice';
    tick();
    breathTimer = setInterval(tick, 1000);
  });

  const loadJournal = async () => {
    try {
      const entries = await request('/journal');
      $('#journal-entries').innerHTML = entries.length ? entries.map((entry) => `
        <article class="journal-entry"><div class="entry-meta"><span>${escapeHtml(entry.entry_date)} · ${escapeHtml(entry.mood)}</span><span class="entry-actions"><button data-edit="${entry.id}">Edit</button><button data-delete="${entry.id}">Delete</button></span></div><p class="entry-text">${escapeHtml(entry.entry_text)}</p></article>`).join('') : '<p class="section-aside">No check-ins yet. Save your first whenever you are ready.</p>';
    } catch (error) { if (token) toast(error.message); }
  };
  $('#entry-date').value = dateToday();
  $('#journal-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const id = $('#journal-id').value;
    const body = { mood: $('#mood').value, entry_text: $('#entry-text').value, entry_date: $('#entry-date').value };
    try {
      await request(`/journal${id ? `/${id}` : ''}`, { method: id ? 'PUT' : 'POST', body: JSON.stringify(body) });
      $('#journal-form').reset();
      $('#journal-id').value = '';
      $('#entry-date').value = dateToday();
      $('#journal-status').textContent = 'Saved with care.';
      await loadJournal();
      toast('Your check-in is saved.');
    } catch (error) { $('#journal-status').textContent = error.message; }
  });
  $('#new-entry').addEventListener('click', () => {
    $('#journal-form').reset();
    $('#journal-id').value = '';
    $('#entry-date').value = dateToday();
    $('#journal-status').textContent = '';
    $('#entry-text').focus();
  });
  $('#journal-entries').addEventListener('click', async (event) => {
    const edit = event.target.closest('[data-edit]');
    const remove = event.target.closest('[data-delete]');
    if (edit) {
      try {
        const entry = await request(`/journal/${edit.dataset.edit}`);
        $('#journal-id').value = entry.id;
        $('#mood').value = entry.mood;
        $('#entry-date').value = entry.entry_date;
        $('#entry-text').value = entry.entry_text;
        $('#entry-text').focus();
      } catch (error) { toast(error.message); }
    }
    if (remove && window.confirm('Delete this check-in? This cannot be undone.')) {
      try { await request(`/journal/${remove.dataset.delete}`, { method: 'DELETE' }); await loadJournal(); toast('Check-in deleted.'); }
      catch (error) { toast(error.message); }
    }
  });

  const loadCategories = async () => {
    try {
      const categories = await request('/categories');
      $('#category-list').innerHTML = categories.map((item) => `<article class="category-item"><strong>${escapeHtml(item.name)}</strong><span>${escapeHtml(item.kind)} · ${escapeHtml(item.slug)}</span><p>${escapeHtml(item.description || 'No description')}</p><button data-category-edit="${item.id}" data-name="${escapeHtml(item.name)}" data-kind="${escapeHtml(item.kind)}" data-slug="${escapeHtml(item.slug)}" data-description="${escapeHtml(item.description || '')}">Edit</button><button data-category-delete="${item.id}">Delete</button></article>`).join('') || '<p class="section-aside">No categories yet.</p>';
    } catch (error) { toast(error.message); }
  };
  $('#category-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    const id = $('#category-id').value;
    const body = { name: $('#category-name').value, kind: $('#category-kind').value, description: $('#category-description').value };
    try {
      await request(`/categories${id ? `/${id}` : ''}`, { method: id ? 'PUT' : 'POST', body: JSON.stringify(body) });
      $('#category-form').reset();
      $('#category-id').value = '';
      $('#category-cancel').classList.add('hidden');
      await loadCategories();
      toast(id ? 'Category updated.' : 'Category created.');
    } catch (error) { toast(error.message); }
  });
  $('#category-cancel').addEventListener('click', () => {
    $('#category-form').reset();
    $('#category-id').value = '';
    $('#category-cancel').classList.add('hidden');
  });
  $('#category-list').addEventListener('click', async (event) => {
    const edit = event.target.closest('[data-category-edit]');
    const remove = event.target.closest('[data-category-delete]');
    if (edit) {
      $('#category-id').value = edit.dataset.categoryEdit;
      $('#category-name').value = edit.dataset.name;
      $('#category-kind').value = edit.dataset.kind;
      $('#category-description').value = edit.dataset.description;
      $('#category-cancel').classList.remove('hidden');
      $('#category-name').focus();
    }
    if (remove && window.confirm('Delete this category? Linked content will remain without a category.')) {
      try { await request(`/categories/${remove.dataset.categoryDelete}`, { method: 'DELETE' }); await loadCategories(); toast('Category deleted.'); }
      catch (error) { toast(error.message); }
    }
  });

  loadAffirmation();
  loadBreathing();
  loadSounds();
  if (token) {
    request('/auth/me').then(setSignedIn).catch(() => setSignedIn(null));
  } else {
    setSignedIn(null);
  }
})();
