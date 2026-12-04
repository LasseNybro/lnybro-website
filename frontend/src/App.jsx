import { useEffect, useState } from 'react'

const menuItems = [
  { label: 'About', href: '/about', children: [] },
  {
    label: 'Projects',
    href: '/projects',
    children: [{ label: 'Scaleway setup', href: '/projects/scaleway' }],
  },
  { label: 'Contact', href: '/contact', children: [] },
]

function Arrow() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M5 12h14M13 6l6 6-6 6" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  )
}

function navigate(event, href, closeMenu) {
  if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
  event.preventDefault()
  closeMenu()
  window.history.pushState({}, '', href)
  window.dispatchEvent(new PopStateEvent('popstate'))
  const hashIndex = href.indexOf('#')
  if (hashIndex !== -1) {
    window.setTimeout(() => {
      document.querySelector(href.slice(hashIndex))?.scrollIntoView({ behavior: 'smooth' })
    }, 0)
  } else {
    window.scrollTo({ top: 0 })
  }
}

export default function App() {
  const [menuOpen, setMenuOpen] = useState(false)
  const [path, setPath] = useState(window.location.pathname)

  useEffect(() => {
    const updatePath = () => setPath(window.location.pathname)
    window.addEventListener('popstate', updatePath)
    document.body.style.overflow = menuOpen ? 'hidden' : ''
    return () => {
      window.removeEventListener('popstate', updatePath)
      document.body.style.overflow = ''
    }
  }, [menuOpen])

  const closeMenu = () => setMenuOpen(false)

  const header = (
    <header className="nav">
      <a className="brand" href="/" aria-label="Lnybro home" onClick={(event) => navigate(event, '/', closeMenu)}>
        LN<span>Y</span>BRO
      </a>

      <nav className="desktop-menu" aria-label="Main navigation">
        {menuItems.map((item) => (
          item.children.length ? (
            <div className="menu-item has-dropdown" key={item.label}>
              <a href={item.href} onClick={(event) => navigate(event, item.href, closeMenu)}>
                {item.label}<span className="dropdown-caret">⌄</span>
              </a>
              <div className="dropdown" aria-label={`${item.label} subpages`}>
                {item.children.map((child) => (
                  <a href={child.href} key={child.href} onClick={(event) => navigate(event, child.href, closeMenu)}>
                    {child.label}<Arrow />
                  </a>
                ))}
              </div>
            </div>
          ) : (
            <a className="menu-link" href={item.href} key={item.label} onClick={(event) => navigate(event, item.href, closeMenu)}>{item.label}</a>
          )
        ))}
      </nav>

      <button
        className={`menu-button ${menuOpen ? 'is-open' : ''}`}
        type="button"
        aria-expanded={menuOpen}
        aria-controls="mobile-menu"
        aria-label={menuOpen ? 'Close menu' : 'Open menu'}
        onClick={() => setMenuOpen((open) => !open)}
      >
        <span /><span />
      </button>
    </header>
  )

  const mobileMenu = (
    <aside id="mobile-menu" className={`mobile-menu ${menuOpen ? 'is-open' : ''}`} aria-hidden={!menuOpen}>
      <nav aria-label="Mobile navigation">
        {menuItems.map((item, index) => (
          <div className="mobile-menu-item" key={item.label}>
            <a href={item.href} onClick={(event) => navigate(event, item.href, closeMenu)}>
              <span>0{index + 1}</span>{item.label}<Arrow />
            </a>
            {item.children.length > 0 && (
              <div className="mobile-submenu">
                {item.children.map((child) => (
                  <a href={child.href} key={child.href} onClick={(event) => navigate(event, child.href, closeMenu)}>{child.label}</a>
                ))}
              </div>
            )}
          </div>
        ))}
      </nav>
    </aside>
  )

  if (path === '/projects') {
    return (
      <main>
        {header}
        <section className="projects-page">
          <div className="project-heading">
            <p className="section-label">Projects / 01</p>
            <h1>Projects</h1>
          </div>
          <div className="project-list">
            <a className="project-card" href="/projects/scaleway" onClick={(event) => navigate(event, '/projects/scaleway', closeMenu)}>
              <div>
                <p className="project-type">Cloud infrastructure</p>
                <h2>Scaleway setup</h2>
                <p>Infrastructure and deployment configuration for this personal system.</p>
              </div>
            </a>
          </div>
        </section>
        {mobileMenu}
      </main>
    )
  }

  if (path === '/projects/scaleway') {
    return (
      <main>
        {header}
        <section className="project-page">
          <div className="project-heading">
            <p className="section-label">Projects / Scaleway setup</p>
            <h1>Scaleway setup</h1>
          </div>

          <div className="project-layout">
            <div className="project-description">
              <p className="project-type">Cloud infrastructure</p>
              <h2>Overview</h2>
              <p>This project documents the infrastructure used to host and operate my personal projects.</p>
              <p>It covers repeatable environments, deployment automation, networking, and the runtime services behind this website.</p>
            </div>

            <div className="status-card" aria-label="Scaleway system status">
              <div className="status-top">
                <span>System status</span>
                <span className="status-dot">Operational</span>
              </div>
              <table>
                <tbody>
                  <tr><th scope="row">Cloud Provider</th><td>Scaleway</td></tr>
                  <tr><th scope="row">Region</th><td>Amsterdam (nl-ams)</td></tr>
                  <tr><th scope="row">Language</th><td>OpenTofu / Terraform</td></tr>
                  <tr><th scope="row">Deployment</th><td>GitHub Actions</td></tr>
                </tbody>
              </table>
            </div>
          </div>

          <a className="back-link" href="/projects" onClick={(event) => navigate(event, '/projects', closeMenu)}>← All projects</a>
        </section>
        {mobileMenu}
      </main>
    )
  }

  if (path === '/about') {
    return (
      <main>
        {header}
        <section className="subpage">
          <p className="section-label">01 / About</p>
          <h1>Cloud engineering &amp; infrastructure.</h1>
          <p className="subpage-copy">I’m a cloud engineer based in Denmark. I build and operate infrastructure, automate deployments, and document practical projects along the way.</p>
        </section>
        {mobileMenu}
      </main>
    )
  }

  if (path === '/contact') {
    return (
      <main>
        {header}
        <section className="subpage contact-subpage">
          <p className="section-label">03 / Contact</p>
          <h1>Keep in touch.</h1>
          <a className="contact-link" href="mailto:hello@lnybro.com">hello@lnybro.com <Arrow /></a>
        </section>
        {mobileMenu}
      </main>
    )
  }

  return (
    <main>
      {header}
      <section id="top" className="hero" aria-labelledby="hero-title">
        <div className="hero-copy">
          <h1 id="hero-title">
            Personal systems<br />
            <em>made real.</em>
          </h1>
          <p className="hero-summary">
            A collection of projects exploring infrastructure, software, and the systems behind them.
          </p>
        </div>

        <div className="hero-footer">
          <p>Explore the project collection</p>
          <a className="circle-link" href="/projects" aria-label="Explore projects" onClick={(event) => navigate(event, '/projects', closeMenu)}><Arrow /></a>
        </div>
      </section>
      {mobileMenu}
    </main>
  )
}
