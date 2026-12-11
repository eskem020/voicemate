(() => {
  'use strict';
  const $ = (s) => document.querySelector(s);
  const menu = $('.menu-toggle');
  const nav = $('#nav-links');
  const closeMenu = () => { menu.setAttribute('aria-expanded', 'false'); nav.classList.remove('is-open'); };
  menu.addEventListener('click', () => {
    const open = menu.getAttribute('aria-expanded') !== 'true';
    menu.setAttribute('aria-expanded', String(open)); nav.classList.toggle('is-open', open);
  });
  nav.querySelectorAll('a').forEach(a => a.addEventListener('click', closeMenu));
  document.addEventListener('keydown', e => { if (e.key === 'Escape') closeMenu(); });

  const tours = {
    capture: { number: '01 / CAPTURE', title: 'Start with what you want to say.', copy: 'Use the microphone to turn recognized speech into text, then review your saved captures in History. Start with a short phrase and take your time.', image: 'web-history', alt: 'Four saved speech segments in the VoiceMate History page' },
    teach: { number: '02 / TEACH', title: 'Give a recurring word its intended meaning.', copy: 'Teach a correction for a word that is often misheard. Enter what was heard, add the intended replacement, and save it to your Learned Corrections list.', image: 'web-corrections', alt: 'The Learned Corrections list containing day to morning and watre to water' },
    practice: { number: '03 / PRACTICE', title: 'Make a little time for your voice.', copy: 'Open Trained Voice, try a short phrase, and review the heard and corrected text. Keep practice feedback, session progress and estimated practice time in view.', image: 'web-training', alt: 'Trained Voice web interface showing saved sessions, progress and microphone controls' },
    track: { number: '04 / TRACK', title: 'Find your next small milestone.', copy: 'Review your streak, learned words, captured sentences and badge tasks. Follow the listed conditions to see what is next in your practice journey.', image: 'web-progress', alt: 'VoiceMate Progress page with correction totals and automatic badge tasks' }
  };
  const tabs = [...document.querySelectorAll('[data-tour]')];
  function selectTour(button) {
    const data = tours[button.dataset.tour];
    tabs.forEach(tab => { const chosen = tab === button; tab.setAttribute('aria-selected', String(chosen)); tab.tabIndex = chosen ? 0 : -1; });
    $('#workflow-panel').setAttribute('aria-labelledby', button.id);
    $('#tour-number').textContent = data.number; $('#tour-title').textContent = data.title; $('#tour-copy').textContent = data.copy;
    $('#tour-image').src = `/assets/screens/${data.image}.webp`; $('#tour-image').alt = data.alt;
  }
  tabs.forEach((tab, index) => {
    tab.addEventListener('click', () => selectTour(tab));
    tab.addEventListener('keydown', event => {
      let target;
      if (event.key === 'ArrowRight') target = tabs[(index + 1) % tabs.length];
      if (event.key === 'ArrowLeft') target = tabs[(index + tabs.length - 1) % tabs.length];
      if (event.key === 'Home') target = tabs[0];
      if (event.key === 'End') target = tabs[tabs.length - 1];
      if (target) { event.preventDefault(); selectTour(target); target.focus(); }
    });
  });

  const shots = [
    {platform:'android',name:'android-training',title:'Trained Voice',caption:'Actual microphone result and a learned word correction.'},
    {platform:'android',name:'android-history',title:'Your speech history',caption:'Saved captures, ready to review on the phone.'},
    {platform:'android',name:'android-progress',title:'Practice milestones',caption:'Streaks, learned words and automatic badge tasks.'},
    {platform:'web',name:'web-training',title:'Your training workspace',caption:'Session summaries, recording controls and practice feedback.'},
    {platform:'web',name:'web-corrections',title:'Words you have taught',caption:'Review the heard word and its saved replacement.'},
    {platform:'web',name:'web-history',title:'Saved speech captures',caption:'Find earlier transcripts using History.'},
    {platform:'web',name:'web-cloud',title:'Cloud and sessions',caption:'Sync status, saved record totals and connected sessions.'},
    {platform:'web',name:'web-notifications',title:'Activity notifications',caption:'Training and word events with category filters.'},
    {platform:'web',name:'web-progress',title:'Your next task',caption:'See progress and requirements for the next badge.'},
    {platform:'admin',name:'admin-badges',title:'Badge management',caption:'Configure practice tiers and their automatic tasks.'},
    {platform:'admin',name:'admin-analytics',title:'Engagement overview',caption:'Review summaries derived from saved account activity.'},
    {platform:'admin',name:'admin-logs',title:'Activity Logs',caption:'Read-only events with search and module, role and status filters.'}
  ];
  const platforms = {android:'Android app',web:'Web application',admin:'Administrator'};
  let platform = 'android';
  let selected = 0;
  let opener;
  const dialog = $('#screenshot-dialog');
  const cards = shots.map((shot, index) => {
    const card = document.createElement('button');
    card.className = 'gallery-card'; card.dataset.platform = shot.platform; card.type = 'button';
    card.setAttribute('aria-label', `Enlarge ${platforms[shot.platform]} screenshot: ${shot.title}`);
    const picture = document.createElement('span'); picture.className = 'gallery-picture';
    const image = document.createElement('img'); image.src = `/assets/screens/${shot.name}.webp`; image.alt = shot.caption; image.loading = 'lazy'; image.decoding = 'async'; image.width = shot.platform === 'android' ? 650 : 1440; image.height = shot.platform === 'android' ? 1357 : 960; picture.append(image);
    const info = document.createElement('span'); info.className = 'gallery-info';
    const title = document.createElement('strong'); title.textContent = shot.title;
    const caption = document.createElement('small'); caption.textContent = platforms[shot.platform];
    const expand = document.createElement('span'); expand.className = 'expand-icon'; expand.textContent = '↗'; expand.setAttribute('aria-hidden','true');
    info.append(title,caption,expand); card.append(picture,info); $('#gallery').append(card);
    card.addEventListener('click', () => { opener = card; selected = index; updateDialog(); dialog.showModal(); document.body.style.overflow = 'hidden'; $('#close-dialog').focus(); });
    return card;
  });
  function filterGallery(value) {
    platform = value;
    cards.forEach((card, i) => { card.hidden = shots[i].platform !== value; });
    document.querySelectorAll('[data-platform-filter]').forEach(button => button.setAttribute('aria-pressed', String(button.dataset.platformFilter === value)));
    $('#gallery-status').textContent = `${shots.filter(s => s.platform === value).length} ${platforms[value]} screenshots`;
  }
  document.querySelectorAll('[data-platform-filter]').forEach(button => button.addEventListener('click', () => filterGallery(button.dataset.platformFilter)));
  filterGallery(platform);
  function updateDialog() {
    const shot = shots[selected];
    $('#dialog-image').src = `/assets/screens/${shot.name}.webp`; $('#dialog-image').alt = shot.caption;
    $('#dialog-title').textContent = shot.title; $('#dialog-platform').textContent = platforms[shot.platform]; $('#dialog-caption').textContent = shot.caption;
  }
  function nextShot(direction) {
    const group = shots.map((s,i) => s.platform === platform ? i : -1).filter(i => i >= 0);
    selected = group[(group.indexOf(selected) + direction + group.length) % group.length]; updateDialog();
  }
  $('#close-dialog').addEventListener('click', () => dialog.close());
  $('#previous-shot').addEventListener('click', () => nextShot(-1)); $('#next-shot').addEventListener('click', () => nextShot(1));
  dialog.addEventListener('click', event => { if (event.target === dialog) { const r = dialog.getBoundingClientRect(); if (event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) dialog.close(); } });
  dialog.addEventListener('keydown', e => { if (e.key === 'ArrowRight') { e.preventDefault(); nextShot(1); } if (e.key === 'ArrowLeft') { e.preventDefault(); nextShot(-1); } });
  dialog.addEventListener('close', () => { document.body.style.overflow = ''; opener?.focus(); });

  const video = $('#demo-video');
  const chapterItems = [
    {title:'Overview', id:'intro'}, {title:'Register & verify', id:'access'}, {title:'Password recovery', id:'recovery'},
    {title:'Android training', id:'training'}, {title:'Notifications', id:'notifications'}, {title:'Administrator', id:'dashboard'}, {title:'Activity Logs', id:'logs'}
  ];
  const chapters = window.VOICEMATE_CHAPTERS || [];
  chapterItems.forEach(item => {
    const chapter = chapters.find(c => c.id === item.id); if (!chapter) return;
    const button = document.createElement('button'); button.type = 'button';
    const timestamp = `${Math.floor(chapter.time / 60)}:${String(Math.floor(chapter.time % 60)).padStart(2,'0')}`;
    button.textContent = `${timestamp}  ${item.title}`; button.setAttribute('aria-label', `Play ${item.title} at ${timestamp}`);
    button.addEventListener('click', async () => {
      $('#video-status').textContent = `Loading ${item.title}…`;
      try {
        if (video.readyState < 1) { video.preload = 'auto'; video.load(); await new Promise((resolve,reject) => { video.addEventListener('loadedmetadata',resolve,{once:true}); video.addEventListener('error',reject,{once:true}); }); }
        video.currentTime = chapter.time;
        await video.play(); $('#video-status').textContent = `Now playing: ${item.title}`;
      } catch { $('#video-status').textContent = 'Select Play to continue, or use Download video to watch the MP4.'; }
    });
    $('#chapters').append(button);
  });
  video.addEventListener('error', () => { $('#video-status').textContent = 'The embedded video could not load. Use Download video to open the MP4.'; });
})();
