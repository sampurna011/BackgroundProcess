import UIKit
import Combine

class ViewController: UIViewController {

    // MARK: - UI
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.text = "No background fetch yet"
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let lastFetchLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 13)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var scheduleButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Schedule Background Refresh"
        config.cornerStyle = .medium
        let btn = UIButton(configuration: config)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.addTarget(self, action: #selector(scheduleRefreshTapped), for: .touchUpInside)
        return btn
    }()

    private lazy var fetchNowButton: UIButton = {
        var config = UIButton.Configuration.bordered()
        config.title = "Simulate Fetch Now (Debug)"
        config.cornerStyle = .medium
        let btn = UIButton(configuration: config)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.addTarget(self, action: #selector(fetchNowTapped), for: .touchUpInside)
        return btn
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Background Refresh Demo"
        view.backgroundColor = .systemBackground
        setupUI()
        refreshUI()

        // Observe when app returns to foreground to update displayed data
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    // MARK: - Setup
    private func setupUI() {
        let stack = UIStackView(arrangedSubviews: [statusLabel, lastFetchLabel, scheduleButton, fetchNowButton])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    // MARK: - Actions
    @objc private func scheduleRefreshTapped() {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
        appDelegate.scheduleBackgroundRefresh()

        let alert = UIAlertController(
            title: "Scheduled",
            message: "Background refresh has been scheduled. The system will run it when conditions allow (battery, connectivity, usage patterns).",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc private func fetchNowTapped() {
        statusLabel.text = "Fetching…"
        fetchNowButton.isEnabled = false

        APIService().fetchData { [weak self] result in
            self?.fetchNowButton.isEnabled = true
            switch result {
            case .success(let data):
                UserDefaults.standard.set(data.message, forKey: "lastFetchedMessage")
                UserDefaults.standard.set(Date(), forKey: "lastFetchDate")
                self?.refreshUI()
            case .failure(let error):
                self?.statusLabel.text = "Error: \(error.localizedDescription)"
            }
        }
    }

    @objc private func appDidBecomeActive() {
        refreshUI()
    }

    // MARK: - Helpers
    private func refreshUI() {
        let message = UserDefaults.standard.string(forKey: "lastFetchedMessage") ?? "None"
        let date = UserDefaults.standard.object(forKey: "lastFetchDate") as? Date

        statusLabel.text = "Last fetched data:\n\"\(message)\""

        if let date = date {
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .medium
            lastFetchLabel.text = "Fetched at: \(formatter.string(from: date))"
        } else {
            lastFetchLabel.text = "Never fetched"
        }
        
        
            let publisher = [1,2,3,4,5].publisher
          let cancel =  publisher
                         .map { $0 * 2}
                         .filter { $0 > 5 }
                         .sink { print($0) }
   
        
    }
    
}
