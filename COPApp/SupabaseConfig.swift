import Foundation

enum SupabaseConfig {
    static let url = URL(string: "https://uanqfgtqhenqbxkhdsge.supabase.co")!

    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVhbnFmZ3RxaGVucWJ4a2hkc2dlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc1MDU1OTEsImV4cCI6MjA5MzA4MTU5MX0.rXxVwcPOUBOcqSHV7jhKvVcu_d9LkHXGp4GaoO--aLY"

    static var isConfigured: Bool {
        !anonKey.hasPrefix("REPLACE_")
    }
}
