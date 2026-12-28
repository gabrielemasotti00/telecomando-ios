import UIKit
import WebKit

/// Apre a tutto schermo la pagina del telecomando (il server sul PC). Il link con la chiave si incolla
/// al primo avvio e resta salvato sul dispositivo: nel codice non c'è nessun segreto.
final class ViewController: UIViewController, WKNavigationDelegate {
    private let web = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
    private let panel = UIStackView()
    private let msg = UILabel()
    private let saveKey = "remote-url"
    private let bg = UIColor(red: 0.043, green: 0.051, blue: 0.078, alpha: 1)

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = bg
        web.isOpaque = false
        web.backgroundColor = bg
        web.scrollView.backgroundColor = bg
        web.scrollView.contentInsetAdjustmentBehavior = .never  // la pagina gestisce da sola le zone sicure
        web.scrollView.bounces = false
        web.navigationDelegate = self
        web.frame = view.bounds
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(web)

        msg.textColor = .white
        msg.numberOfLines = 0
        msg.textAlignment = .center
        let retry = UIButton(type: .system, primaryAction: UIAction(title: "Riprova") { [weak self] _ in self?.load() })
        let change = UIButton(type: .system, primaryAction: UIAction(title: "Cambia link") { [weak self] _ in self?.askLink() })
        panel.axis = .vertical
        panel.spacing = 14
        panel.alignment = .center
        panel.translatesAutoresizingMaskIntoConstraints = false
        [msg, retry, change].forEach { panel.addArrangedSubview($0) }
        panel.isHidden = true
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            if self?.panel.isHidden == false { self?.load() }
        }
    }

    private var started = false
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !started { started = true; load() }  // l'avviso del link si può mostrare solo a vista già in finestra
    }

    private func load() {
        guard let s = UserDefaults.standard.string(forKey: saveKey), let url = URL(string: s) else { return askLink() }
        panel.isHidden = true
        web.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15))
    }

    private func askLink() {
        let a = UIAlertController(title: "Link del telecomando", message: "Incolla il link completo, compreso ?k=…", preferredStyle: .alert)
        a.addTextField { $0.placeholder = "http://192.168.178.24:8765/?k=…"; $0.keyboardType = .URL; $0.autocapitalizationType = .none; $0.autocorrectionType = .no }
        a.addAction(UIAlertAction(title: "Annulla", style: .cancel) { [weak self] _ in self?.fail("Nessun link impostato.") })
        a.addAction(UIAlertAction(title: "Salva", style: .default) { [weak self, weak a] _ in
            let t = (a?.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard let u = URL(string: t), ["http", "https"].contains(u.scheme ?? "") else { return self?.fail("Link non valido.") ?? () }
            UserDefaults.standard.set(t, forKey: self?.saveKey ?? "")
            self?.load()
        })
        present(a, animated: true)
    }

    private func fail(_ text: String, _ error: Error? = nil) {
        NSLog("FAIL: \(text) \(String(describing: error))")
        msg.text = text + (error.map { "\n(\($0.localizedDescription))" } ?? "") + "\nControlla che il PC sia acceso, il server avviato e di essere sul Wi-Fi di casa."
        panel.isHidden = false
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail("Non riesco a raggiungere il telecomando.", error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail("Connessione interrotta.", error) }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { NSLog("FINISH"); panel.isHidden = true }
}
