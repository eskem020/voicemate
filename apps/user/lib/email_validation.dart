/// Lightweight form validation; Firebase remains the authority for account email.
/// Plus aliases are valid addresses and must work in sign-up and recovery alike.
bool isValidAccountEmail(String email) =>
    RegExp(r'^[\w.+-]+@[\w.-]+\.\w{2,}$').hasMatch(email);
