import { useEffect, useState } from "react";
import { onAuthStateChanged, signInWithEmailAndPassword, signOut } from "firebase/auth";
import { collection, doc, limit, onSnapshot, orderBy, query, setDoc, where } from "firebase/firestore";
import { getDownloadURL, ref as storageRef } from "firebase/storage";
import { auth, call, db, errorText, storage } from "./firebase.js";

const ACTIVE = ["searching", "driver_assigned", "driver_arrived", "in_progress"];
const STAGES = [["searching", "Recherche"], ["driver_assigned", "En route"], ["driver_arrived", "Sur place"], ["in_progress", "En course"]];
const STATUS_FR = { completed: "Terminée", cancelled: "Annulée", no_driver: "Sans chauffeur" };
const FLAG_FR = { too_short: "Course très courte", far_from_dropoff: "Finie loin de l'arrivée" };
const CLASS_FR = { moto: "Moto", standard: "Standard", confort: "Confort" };

/** N'accepte que les adresses web : un lien "javascript:" écrit par un chauffeur ne doit jamais s'ouvrir. */
const safeUrl = (u) => (typeof u === "string" && /^https?:\/\//i.test(u) ? u : null);
const fcfa = (n) => `${Number(n || 0).toLocaleString("fr-FR")} FCFA`;
const when = (t) => (t?.toDate ? t.toDate().toLocaleString("fr-FR", { day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" }) : "—");
const minutesSince = (t) => (t?.toMillis ? Math.max(0, Math.round((Date.now() - t.toMillis()) / 60000)) : 0);
const plural = (n, one, many) => `${n} ${n > 1 ? many : one}`;
const idleText = (m) => (m < 1 ? "À l'instant" : m < 60 ? `Sans activité depuis ${m} min` : `Sans activité depuis ${Math.floor(m / 60)} h ${String(m % 60).padStart(2, "0")}`);
/** Une course attend trop longtemps à une étape : on la met en avant. */
const isStale = (r) => minutesSince(r.updatedAt) >= (r.status === "searching" ? 4 : r.status === "in_progress" ? 90 : 20);

function useQuery(makeQuery, deps = []) {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState(null);
  useEffect(() => onSnapshot(
    makeQuery(),
    (snap) => setRows(snap.docs.map((d) => ({ id: d.id, ...d.data() }))),
    (e) => setError(e.message),
  // eslint-disable-next-line react-hooks/exhaustive-deps
  ), deps);
  return [rows, error];
}

function useAction(setNote) {
  const [busy, setBusy] = useState(false);
  const run = async (label, fn, confirmText) => {
    if (confirmText && !window.confirm(confirmText)) return;
    setBusy(true);
    try { await fn(); setNote({ ok: true, text: `${label} : c'est fait.` }); }
    catch (e) { setNote({ ok: false, text: `${label} : ${errorText(e)}` }); }
    finally { setBusy(false); }
  };
  return [busy, run];
}

function Login() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [err, setErr] = useState("");
  const submit = async (e) => {
    e.preventDefault();
    try { await signInWithEmailAndPassword(auth, email, password); }
    catch { setErr("E-mail ou mot de passe incorrect."); }
  };
  return (
    <div className="gate"><div className="sheet">
      <div className="mark" style={{ color: "var(--ink)" }}>YANDO <i>EXPRESS</i></div>
      <h1>Administration</h1>
      <p className="meta">Réservé à l'équipe de Yando Express.</p>
      {err && <div className="toast err" role="alert">{err}</div>}
      <form onSubmit={submit}>
        <input type="email" aria-label="E-mail" placeholder="E-mail" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required />
        <input type="password" aria-label="Mot de passe" placeholder="Mot de passe" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} required />
        <button className="btn go">Se connecter</button>
      </form>
    </div></div>
  );
}

function DocButton({ path, label }) {
  const open = async () => {
    try { window.open(await getDownloadURL(storageRef(storage, path)), "_blank", "noopener"); }
    catch { alert("Ce document est introuvable dans le stockage."); }
  };
  return <button className="btn quiet" onClick={open}>{label}</button>;
}

const DOC_FR = { license: "Permis", idCard: "Pièce d'identité", vehicleDocs: "Papiers du véhicule" };

function Drivers({ setNote, pending, changes, active }) {
  const [busy, run] = useAction(setNote);
  const asking = pending.length + changes.length;
  return (
    <>
      <p className="lead">{asking === 0 ? "Aucun dossier ne vous attend." : `${plural(pending.length, "dossier attend", "dossiers attendent")} une réponse.`}</p>
      <p className="lead-sub">Un chauffeur ne reçoit des courses qu'après votre validation. Ouvrez ses documents avant de répondre.</p>

      {pending.length > 0 && <div className="sheet">
        {pending.map((d) => (
          <div className="line" key={d.id}>
            <div>
              <h3>{d.name}</h3>
              <div className="meta">{d.phone} · {CLASS_FR[d.vehicleClass] || d.vehicleClass} · {d.vehicle?.model} {d.vehicle?.color}, plaque {d.vehicle?.plate}</div>
              <div className="chips">
                {Object.entries(d.documents || {}).map(([k, v]) => <DocButton key={k} path={v} label={DOC_FR[k] || k} />)}
                {safeUrl(d.photoUrl) && <a className="btn quiet" href={safeUrl(d.photoUrl)} target="_blank" rel="noreferrer">Photo</a>}
              </div>
            </div>
            <div className="acts">
              <button className="btn go" disabled={busy} onClick={() => run("Validation", () => call("validateDriver", { driverId: d.id, approve: true }), `Valider ${d.name} ? Il pourra recevoir des courses.`)}>Valider</button>
              <button className="btn stop" disabled={busy} onClick={() => { const reason = window.prompt("Pourquoi refuser ? Le chauffeur lira ce message."); if (reason) run("Refus", () => call("validateDriver", { driverId: d.id, approve: false, reason })); }}>Refuser</button>
            </div>
          </div>))}
      </div>}

      {changes.length > 0 && <>
        <h2>Changements de profil demandés</h2>
        <p className="hint">Un chauffeur validé ne peut plus modifier son véhicule ni ses papiers seul. Comparez avec son dossier avant d'approuver.</p>
        <div className="sheet">{changes.map((c) => (
          <div className="line" key={c.id}>
            <div><h3>{active.find((a) => a.id === c.driverId)?.name || c.driverId}</h3><div className="meta">{Object.entries(c.changes || {}).map(([k, v]) => `${k} : ${typeof v === "object" ? JSON.stringify(v) : v}`).join(" · ")}</div></div>
            <div className="acts">
              <button className="btn go" disabled={busy} onClick={() => run("Changement", () => call("reviewProfileChange", { requestId: c.id, approve: true }))}>Approuver</button>
              <button className="btn quiet" disabled={busy} onClick={() => run("Changement", () => call("reviewProfileChange", { requestId: c.id, approve: false }))}>Refuser</button>
            </div>
          </div>))}</div>
      </>}

      <h2>Chauffeurs <small>{active.length}</small></h2>
      <p className="hint">Suspendre un chauffeur lui retire l'accès tout de suite. S'il a une course en cours, traitez-la d'abord dans « Courses ».</p>
      {active.length === 0 ? <p className="empty">Aucun chauffeur validé pour l'instant.</p> : <div className="sheet"><table className="ledger">
        <thead><tr><th>Chauffeur</th><th>Gamme</th><th className="num">À reverser</th><th /></tr></thead>
        <tbody>{active.map((d) => (
          <tr key={d.id}>
            <td><b>{d.name}</b> {d.status === "suspended" && <span className="pill bad">Suspendu</span>}<div className="meta">{d.phone}</div></td>
            <td>{CLASS_FR[d.vehicleClass] || d.vehicleClass}</td>
            <td className="num">{fcfa(d.commissionDue)}</td>
            <td><div className="pay">{d.status === "approved"
              ? <button className="btn quiet" disabled={busy} onClick={() => { const reason = window.prompt("Pourquoi suspendre ce chauffeur ?"); if (reason) run("Suspension", () => call("suspendDriver", { driverId: d.id, suspend: true, reason })); }}>Suspendre</button>
              : <button className="btn quiet" disabled={busy} onClick={() => run("Réactivation", () => call("suspendDriver", { driverId: d.id, suspend: false }), `Réactiver ${d.name} ?`)}>Réactiver</button>}</div></td>
          </tr>))}</tbody>
      </table></div>}
    </>
  );
}

function RideLine({ r, actions }) {
  const idx = STAGES.findIndex(([s]) => s === r.status);
  const live = idx >= 0;
  const stale = live && isStale(r);
  return (
    <div className={`line ${stale ? "stale" : ""}`}>
      <div>
        <h3>{r.passengerName || "Passager"}{r.driver?.name ? `, avec ${r.driver.name}` : ""}</h3>
        <div className="route">{r.pickup?.label}<span>vers</span>{r.dropoff?.label}</div>
        {live ? <>
          <div className="stages" aria-label={`Étape : ${STAGES[idx][1]}`}>
            {STAGES.map(([s, label], i) => <div key={s} className={`stage ${i < idx ? "done" : i === idx ? "now" : ""}`}>{label}</div>)}
          </div>
          <div className="idle">{idleText(minutesSince(r.updatedAt))}</div>
        </> : <div className="chips">
          <span className="pill">{STATUS_FR[r.status] || r.status}</span>
          {(r.flags || []).map((f) => <span key={f} className="pill warn">{FLAG_FR[f] || f}</span>)}
        </div>}
        <div className="meta" style={{ marginTop: 8 }}>{fcfa(r.price)} · commandée {when(r.createdAt)}</div>
      </div>
      {actions && <div className="acts">{actions}</div>}
    </div>
  );
}

function Rides({ setNote }) {
  const [rides, error] = useQuery(() => query(collection(db, "rides"), orderBy("createdAt", "desc"), limit(100)));
  const [busy, run] = useAction(setNote);
  const live = rides.filter((r) => ACTIVE.includes(r.status)).sort((a, b) => Number(isStale(b)) - Number(isStale(a)));
  const flagged = rides.filter((r) => r.status === "completed" && r.flags?.length);
  const history = rides.filter((r) => !ACTIVE.includes(r.status) && !(r.status === "completed" && r.flags?.length)).slice(0, 25);
  const stuck = live.filter(isStale).length;
  return (
    <>
      {error && <div className="toast err">{error}</div>}
      <p className="lead">{live.length === 0 ? "Aucune course en cours." : `${plural(live.length, "course en cours", "courses en cours")}${stuck ? `, ${stuck} semble${stuck > 1 ? "nt" : ""} bloquée${stuck > 1 ? "s" : ""}` : ""}.`}</p>
      <p className="lead-sub">Les courses qui attendent trop longtemps à une étape passent en haut, en orange. Annuler ne coûte rien au passager.</p>
      {live.length > 0 && <div className="sheet">{live.map((r) => (
        <RideLine key={r.id} r={r} actions={<>
          {r.status === "in_progress" && <button className="btn go" disabled={busy} onClick={() => run("Fin de course", () => call("adminCompleteRide", { rideId: r.id }), "Terminer cette course à la place du chauffeur ? Le paiement et la commission seront calculés comme d'habitude.")}>Terminer</button>}
          <button className="btn stop" disabled={busy} onClick={() => { const reason = window.prompt("Pourquoi annuler ? Le passager lira ce message."); if (reason) run("Annulation", () => call("adminCancelRide", { rideId: r.id, reason })); }}>Annuler</button>
        </>} />))}</div>}

      {flagged.length > 0 && <>
        <h2>À vérifier <small>{flagged.length}</small></h2>
        <p className="hint">Courses terminées qui sortent de l'ordinaire. Appelez le chauffeur ou le passager si le doute persiste.</p>
        <div className="sheet">{flagged.map((r) => <RideLine key={r.id} r={r} />)}</div>
      </>}

      <h2>Dernières courses</h2>
      {history.length === 0 ? <p className="empty">L'historique apparaîtra ici dès la première course terminée.</p> : <div className="sheet">{history.map((r) => <RideLine key={r.id} r={r} />)}</div>}
    </>
  );
}

function Money({ setNote, debtors }) {
  const [pending] = useQuery(() => query(collection(db, "payments"), where("status", "==", "pending")));
  const [history] = useQuery(() => query(collection(db, "commissionPayments"), orderBy("createdAt", "desc"), limit(20)));
  const [busy, run] = useAction(setNote);
  const [amounts, setAmounts] = useState({});
  const total = debtors.reduce((s, d) => s + (d.commissionDue || 0), 0);
  return (
    <>
      <p className="lead">{total === 0 ? "Aucune commission à récupérer." : `${fcfa(total)} à récupérer auprès des chauffeurs.`}</p>
      <p className="lead-sub">Quand un client paie en espèces, le chauffeur garde l'argent et doit reverser la commission. Saisissez chaque versement dès que vous le recevez.</p>

      {debtors.length > 0 && <div className="sheet"><table className="ledger">
        <thead><tr><th>Chauffeur</th><th className="num">Doit</th><th className="num">Montant reçu</th></tr></thead>
        <tbody>{debtors.map((d) => (
          <tr key={d.id}>
            <td><b>{d.name}</b><div className="meta">{d.phone}</div></td>
            <td className="num">{fcfa(d.commissionDue)}</td>
            <td><div className="pay">
              <input type="number" min="1" max={d.commissionDue} inputMode="numeric" aria-label={`Montant reçu de ${d.name}`} placeholder="FCFA" value={amounts[d.id] ?? ""} onChange={(e) => setAmounts({ ...amounts, [d.id]: e.target.value })} />
              <button className="btn go" disabled={busy || !amounts[d.id]} onClick={() => run("Versement", () => call("recordCommissionPayment", { driverId: d.id, amount: Number(amounts[d.id]), note: "Saisi depuis l'administration" }).then(() => setAmounts({ ...amounts, [d.id]: "" })), `Enregistrer ${fcfa(amounts[d.id])} reçus de ${d.name} ?`)}>Enregistrer</button>
            </div></td>
          </tr>))}</tbody>
      </table></div>}

      {pending.length > 0 && <>
        <h2>Paiements à confirmer <small>{pending.length}</small></h2>
        <p className="hint">Mobile Money sans validation automatique : vérifiez le SMS ou le reçu de l'opérateur, puis saisissez sa référence.</p>
        <div className="sheet">{pending.map((p) => (
          <div className="line" key={p.id}>
            <div><h3>{fcfa(p.amount)}</h3><div className="meta">{p.method === "orange_money" ? "Orange Money" : p.method === "moov_money" ? "Moov Money" : p.method} · course {p.id}</div></div>
            <div className="acts"><button className="btn go" disabled={busy} onClick={() => { const reference = window.prompt("Référence de la transaction (dans le SMS ou le reçu) :"); if (reference) run("Confirmation", () => call("confirmPaymentManually", { rideId: p.id, reference })); }}>Confirmer le paiement</button></div>
          </div>))}</div>
      </>}

      <h2>Versements reçus</h2>
      {history.length === 0 ? <p className="empty">Les versements que vous enregistrez apparaîtront ici.</p> : <div className="sheet"><table className="ledger">
        <thead><tr><th>Date</th><th>Chauffeur</th><th className="num">Montant</th><th className="num">Reste à payer</th></tr></thead>
        <tbody>{history.map((h) => (
          <tr key={h.id}><td>{when(h.createdAt)}</td><td>{debtors.find((d) => d.id === h.driverId)?.name || h.driverId}</td><td className="num">{fcfa(h.amount)}</td><td className="num">{fcfa(h.balanceAfter)}</td></tr>))}</tbody>
      </table></div>}
    </>
  );
}

const CONFIG_FIELDS = [
  ["commissionRate", "Commission (0,15 = 15 %)"], ["cancelFee", "Frais d'annulation (FCFA)"],
  ["freeCancelSeconds", "Annulation gratuite pendant (secondes)"], ["surge", "Majoration des prix (de 1 à 2,5)"],
  ["searchRadiusKm", "Rayon de recherche (km)"], ["maxOffers", "Chauffeurs sollicités avant d'abandonner"],
  ["offerTimeoutSeconds", "Temps pour accepter une course (secondes)"], ["maxCommissionDue", "Commission due maximale (0 = sans limite)"],
  ["minRideSeconds", "Durée minimale d'une course (secondes)"], ["stuckRideHours", "Clôture automatique après (heures)"],
];
const PRICE_FIELDS = [["base", "Prise en charge"], ["perKm", "Par kilomètre"], ["perMinute", "Par minute"], ["minimum", "Prix minimum"]];

function Settings({ setNote }) {
  const [config, setConfig] = useState(null);
  const [prices, setPrices] = useState({});
  useEffect(() => onSnapshot(doc(db, "config", "app"), (s) => setConfig(s.data() || {})), []);
  useEffect(() => {
    const offs = ["moto", "standard", "confort"].map((c) => onSnapshot(doc(db, "pricing", c), (s) => setPrices((p) => ({ ...p, [c]: s.data() || {} }))));
    return () => offs.forEach((f) => f());
  }, []);
  const save = async (label, path, data) => {
    if (!window.confirm(`Enregistrer : ${label} ? Les prochaines courses utiliseront ces valeurs.`)) return;
    try { await setDoc(doc(db, ...path), data, { merge: true }); setNote({ ok: true, text: `${label} : enregistré.` }); }
    catch (e) { setNote({ ok: false, text: `${label} : ${errorText(e)}` }); }
  };
  if (!config) return <p className="lead-sub">Chargement des réglages…</p>;
  return (
    <>
      <p className="lead">Ces valeurs s'appliquent à la prochaine course.</p>
      <p className="lead-sub">Les courses déjà commandées gardent le prix annoncé au client.</p>

      <h2>Tarifs</h2>
      <p className="hint">En FCFA, arrondis au multiple de 25 le plus proche au moment de la commande.</p>
      <div className="prices">{["moto", "standard", "confort"].map((c) => (
        <div className="sheet" key={c}><h3>{CLASS_FR[c]}</h3>
          {PRICE_FIELDS.map(([k, label]) => <label className="field" key={k}>{label}
            <input type="number" inputMode="numeric" value={prices[c]?.[k] ?? ""} onChange={(e) => setPrices({ ...prices, [c]: { ...prices[c], [k]: Number(e.target.value) } })} /></label>)}
          <p><button className="btn go" onClick={() => save(`tarif ${CLASS_FR[c]}`, ["pricing", c], { base: prices[c]?.base, perKm: prices[c]?.perKm, perMinute: prices[c]?.perMinute, minimum: prices[c]?.minimum })}>Enregistrer</button></p>
        </div>))}</div>

      <h2>Fonctionnement</h2>
      <div className="sheet">
        <div className="form-grid">
          {CONFIG_FIELDS.map(([k, label]) => <label className="field" key={k}>{label}
            <input type="number" step="any" inputMode="decimal" value={config[k] ?? ""} onChange={(e) => setConfig({ ...config, [k]: e.target.value === "" ? undefined : Number(e.target.value) })} /></label>)}
          <label className="field">Paiement Mobile Money
            <span style={{ display: "flex", gap: 10, alignItems: "center", marginTop: 8, fontWeight: 500 }}>
              <input type="checkbox" checked={!!config.mobileMoneyEnabled} onChange={(e) => setConfig({ ...config, mobileMoneyEnabled: e.target.checked })} />
              Proposé aux passagers
            </span></label>
        </div>
        <div className="save"><button className="btn go" onClick={() => save("réglages", ["config", "app"], Object.fromEntries(Object.entries(config).filter(([, v]) => v !== undefined)))}>Enregistrer les réglages</button></div>
      </div>
    </>
  );
}

function Shell({ user }) {
  const [tab, setTab] = useState("drivers");
  const [note, setNote] = useState(null);
  const [pending] = useQuery(() => query(collection(db, "drivers"), where("status", "==", "pending")));
  const [active] = useQuery(() => query(collection(db, "drivers"), where("status", "in", ["approved", "suspended"])));
  const [changes] = useQuery(() => query(collection(db, "profileChangeRequests"), where("status", "==", "pending")));
  const [live] = useQuery(() => query(collection(db, "rides"), where("status", "in", ACTIVE)));
  const [debtors] = useQuery(() => query(collection(db, "drivers"), where("commissionDue", ">", 0)));
  useEffect(() => { if (note) { const t = setTimeout(() => setNote(null), 6000); return () => clearTimeout(t); } }, [note]);

  const tabs = [
    ["drivers", "Chauffeurs", pending.length + changes.length],
    ["rides", "Courses", live.filter(isStale).length],
    ["money", "Argent", 0],
    ["settings", "Réglages", 0],
  ];
  return (
    <>
      <header className="top">
        <div className="mark">YANDO <i>EXPRESS</i></div>
        <nav className="tabs" aria-label="Sections">
          {tabs.map(([k, label, n]) => (
            <button key={k} className="tab" aria-current={tab === k ? "page" : undefined} onClick={() => setTab(k)}>
              {label}{n > 0 && <span className="count" aria-label={`${n} à traiter`}>{n}</span>}
            </button>))}
        </nav>
        <div className="who">{user.email}<button className="link" onClick={() => signOut(auth)}>Se déconnecter</button></div>
      </header>
      <main>
        {note && <div className={`toast ${note.ok ? "" : "err"}`} role="status">{note.text}</div>}
        {tab === "drivers" && <Drivers setNote={setNote} pending={pending} changes={changes} active={active} />}
        {tab === "rides" && <Rides setNote={setNote} />}
        {tab === "money" && <Money setNote={setNote} debtors={debtors} />}
        {tab === "settings" && <Settings setNote={setNote} />}
      </main>
    </>
  );
}

export default function App() {
  const [user, setUser] = useState(undefined);
  const [isAdmin, setIsAdmin] = useState(false);
  useEffect(() => onAuthStateChanged(auth, async (u) => {
    setUser(u);
    // Le droit admin vient du serveur ; sans lui, les règles de sécurité refusent de toute façon les données.
    setIsAdmin(u ? (await u.getIdTokenResult(true)).claims.admin === true : false);
  }), []);

  if (user === undefined) return <p className="lead-sub" style={{ padding: 28 }}>Chargement…</p>;
  if (!user) return <Login />;
  if (!isAdmin) return (
    <div className="gate"><div className="sheet">
      <h1>Accès refusé</h1>
      <p className="meta">Ce compte n'a pas le droit d'administrer Yando Express. Connectez-vous avec un compte administrateur.</p>
      <p><button className="btn" onClick={() => signOut(auth)}>Changer de compte</button></p>
    </div></div>
  );
  return <Shell user={user} />;
}
