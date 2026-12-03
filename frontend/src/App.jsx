import { useEffect, useState } from 'react'

const menuItems = ['About', 'Services', 'Work', 'Journal', 'Contact']

function Arrow() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M5 12h14M13 6l6 6-6 6" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  )
}

export default function App() {
  const [menuOpen, setMenuOpen] = useState(false)

  useEffect(() => {
    document.body.style.overflow = menuOpen ? 'hidden' : ''
    return () => { document.body.style.overflow = '' }
  }, [menuOpen])

  return (
    <main>
      <header className="nav">
        <button className="brand" type="button" onClick={() => setMenuOpen(false)} aria-label="Lnybro home">
          LN<span>Y</span>BRO
        </button>

        <nav className="desktop-menu" aria-label="Main navigation">
          {menuItems.map((item) => (
            <button type="button" key={item} onClick={() => setMenuOpen(false)}>
              {item}
            </button>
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
          <span />
          <span />
        </button>
      </header>

      <section className="hero" aria-labelledby="hero-title">
        <div className="hero-copy">
          <p className="eyebrow"><span /> Independent digital studio</p>
          <h1 id="hero-title">
            We make ideas<br />
            <em>feel inevitable.</em>
          </h1>
        </div>

        <div className="hero-footer">
          <p>Strategy, identity, and digital products<br />for ambitious people and companies.</p>
          <button className="circle-link" type="button" aria-label="Explore our work" onClick={() => setMenuOpen(false)}>
            <Arrow />
          </button>
        </div>

        <div className="orb orb-one" />
        <div className="orb orb-two" />
      </section>

      <aside id="mobile-menu" className={`mobile-menu ${menuOpen ? 'is-open' : ''}`} aria-hidden={!menuOpen}>
        <nav aria-label="Mobile navigation">
          {menuItems.map((item, index) => (
            <button type="button" key={item} onClick={() => setMenuOpen(false)}>
              <span>0{index + 1}</span>
              {item}
              <Arrow />
            </button>
          ))}
        </nav>
      </aside>
    </main>
  )
}
