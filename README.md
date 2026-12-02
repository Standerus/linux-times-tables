# Linux Bash Times Tables Project

A console-based maths learning and quiz application written in Bash for primary school teachers and pupils.

The programme is a single Bash script built from functions, with separate pupil and teacher sections. It includes user login with MD5-hashed passwords, times tables practice, quizzes, user management, quiz statistics, and file-based data storage.

## Features

### Pupil Features

- User login system using a text file (`users.txt`).
- Practise addition, subtraction, multiplication, and division tables, with "higher/lower" hints until each answer is correct.
- Take a randomly generated 20-question maths quiz using all four operators.
- Three-life quiz system: two correct answers in a row gain a life, and two wrong answers in a row lose one.
- Type `999` at any time to stop a quiz early.
- Earn Dojo Points based on quiz performance (10+, 13+ and 18+ correct).
- Quiz attempts are saved to timestamped text files for later review.

### Teacher Features

- View all users (password hashes are never displayed).
- Add, edit, and remove pupils, and add new teachers.
- Set each pupil's desk number, class, and highest table number.
- View pupil quiz attempts, newest first.
- View individual pupil statistics (attempts, best score, average score).
- View overall class statistics, including the pupil and desk with the most Dojo Points.
- Leave feedback on the programme, saved to `feedback.txt`.

## Bash Concepts

The project demonstrates several Bash scripting concepts, including:

- Functions and global variables.
- Indexed arrays and associative arrays (used as a 2D array for quiz results).
- Input validation with regular expressions.
- `if`, `case`, `for`, `while`, and `until` control structures.
- Arithmetic expansion and the built-in `RANDOM` variable.
- Password hashing with `md5sum` and hidden password input.
- Text processing with `grep`, `cut`, `tail`, `find`, and `sort`.
- File and directory input/output and redirection.
- Formatted output with `printf`.

## Project Files

- `TimesTables.sh` — the full programme: login, validation, menus, and the pupil and teacher sections.
- `users.txt` — stores user login details, settings, and Dojo Points.
- `quiz_results/` — created automatically after the first quiz, stores one file per quiz attempt.
- `feedback.txt` — created automatically when a teacher leaves feedback.

**The programme will not function correctly without the `users.txt` file present in the same directory as the script.**

## Users File Format

Each line of `users.txt` holds one user, with columns separated by spaces:

```
FirstName Username MD5PasswordHash Level DojoPoints Desk MaxTable Teacher Class
```

Level `1` is a teacher and level `2` is a pupil. Teachers store `0` in the pupil-only columns.

## Demo Accounts

| Username | Password | Role    |
|----------|----------|---------|
| `jsmith` | `1234`   | Teacher |
| `ebrown` | `2345`   | Pupil   |
| `lwalsh` | `3456`   | Pupil   |
| `akelly` | `4567`   | Pupil   |

New users added through the teacher menu need a password of at least 8 letters or numbers.

## How to Run

The programme runs on Linux, macOS, or Windows using WSL or Git Bash.

Open a terminal in the project folder and run:

```bash
chmod +x TimesTables.sh
./TimesTables.sh
```
