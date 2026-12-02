#!/bin/bash
# LINUX Bash Twelve Times Tables Project | Last Modified: 19/11/2026

# USERNAMES:		PASSWORDS:
# jsmith			1234
# ebrown			2345
# lwalsh			3456
# akelly			4567

USERS_FILE="users.txt"		# users file (programme must be run from the same folder)
RESULTS_DIR="quiz_results"		# folder for storing pupil quiz attempt files
FEEDBACK_FILE="feedback.txt"		# teacher developer feedback file, for improvements to future versions of the programme
NUM_QUESTIONS=20		# global setting for number of quiz questions (rows of the QUIZ_RESULTS array)
MAX_DESKS=10		# highest desk (table) number allowed in a classroom

LEVEL=0		# user level, 1 for a teacher or 2 for a pupil (set by login)
CHOICE=0		# menu option chosen by the user (set by teacherMenu and pupilMenu)
TABLE_NUM=0		# table number chosen by the pupil in learnTables
ARITH_OP=0		# arithmetic operator (1 = +, 2 = -, 3 = x, 4 = /)
OP_SYMBOL=""		# set by getOpSymbol
TOTAL_CORRECT=0		# running score of the current quiz attempt
NUMBER=0		# set by readNumber
LETTERS=""		# set by readLetters
SCORE=0		# set by getScore
declare -A QUIZ_RESULTS		# associative array used as a 2D array

# logged-in user details (set by login)
USER_NAME=""
PASSWORD=""
MD5PWD=""
FIRST_NAME=""
DOJO_POINTS=0
DESK_NUM=0
MAX_NUM=0		# highest table number a pupil may be asked
TEACHER=""
CLASS=0

# all users from the users file, one array per column (set by loadUsers)
U_FIRST=()
U_USER=()
U_PASS=()
U_LEVEL=()
U_DOJO=()
U_DESK=()
U_MAX=()
U_TEACHER=()
U_CLASS=()
NUM_USERS=0		# number of rows loaded, also the next free index of the U_ arrays
FOUND=-1		# set by findUser
PUPIL=-1		# set by choosePupil
CLASS_LIST=()		# array indexes of the logged-in teacher's pupils (set by listClass)

####################
# INPUT VALIDATION #
####################

function readNumber()		# for validation of number-type user input (result stored in NUMBER)
{
	NUMBER=""		# reset, otherwise a previous value would skip the loop

	# ^(0|[1-9][0-9]*)$ = digits only, no leading zeroes
	# ${#NUMBER} <= ${#2} = no more digits than the max
	# regex check comes first, so arithmetic only runs on a valid number
	until [[ $NUMBER =~ ^(0|[1-9][0-9]*)$ ]] && (( ${#NUMBER} <= ${#2} && NUMBER >= $1 && NUMBER <= $2 ))
	do
		read NUMBER || exit 1		# read only fails when input ends, so exit instead of looping forever!

		if [[ ! $NUMBER =~ ^(0|[1-9][0-9]*)$ ]] || (( ${#NUMBER} > ${#2} || NUMBER < $1 || NUMBER > $2 )) ;then		# same check as the for the loop, but reversed
			echo "Please enter a number from $1 to $2"
		fi
	done
}

function readLetters()		# validation of letter-type user input
{
	LETTERS=""		# reset, otherwise a previous value would skip the loop

	until [[ $LETTERS =~ ^[A-Za-z]+$ ]]		# one or more letters only (no spaces, so the users file columns never break)
	do
		read -p "$1" LETTERS || exit 1		# read only fails when input ends, so exit instead of looping forever!

		if [[ ! $LETTERS =~ ^[A-Za-z]+$ ]] ;then
			echo "ERROR: Only letters (a-z or A-Z) are allowed"
		fi
	done
}

function readPassword()		# password input (result stored in PASSWORD)
{
	PASSWORD=""		# reset, otherwise a previous value would skip the loop
	local minLen=1		# any length accepted at login, the hash check determines if it is correct

	if [ "$1" == "new" ] ;then		# max 8 char rule when adding/editing a user
		minLen=8
	fi

	until (( ${#PASSWORD} >= minLen )) && [[ $PASSWORD =~ ^[[:alnum:]]+$ ]]		# length of the string & letters and digits check
	do
		read -s -p "Enter the password: " PASSWORD || exit 1		# hide the typing, exit if input ends (Ctrl+D) instead of looping forever
		echo		# also hide the Enter key, so newline printed manually

		if (( ${#PASSWORD} < minLen )) || [[ ! $PASSWORD =~ ^[[:alnum:]]+$ ]] ;then
			echo "ERROR: Password must be at least $minLen characters and only contain letters and numbers"
		fi
	done
}

function hashPassword()		# for encrypting PASSWORD with the MD5 method (result stored in MD5PWD)
{
	MD5PWD="$(printf "%s" "$PASSWORD" | md5sum | cut -d ' ' -f 1)"		# printf "%s" adds no newline, so the hash matches the MD5 Hash Generator website
}

#########
# LOGIN #
#########

function login()		# f. for logging into programme, checks the user against the txt file
{
	local USER_LINE=""
	local LINE_DETAILS=()
	USER_DETAILS=()		# global, stays empty until a matching user is found
	clear

	if [ ! -f "$USERS_FILE" ] ;then		# file exists and is a regular file
		echo "Error opening users file!"
		exit 1		# programme ended with an error
	fi

	echo "WELCOME TO THE TABLE LEARNING SYSTEM"
	echo

	until [ ${#USER_DETAILS[@]} -ne 0 ]		# repeat while not logged in!
	do
		readLetters "Enter your username (e.g. jsmith): "
		USER_NAME=$LETTERS
		readPassword
		hashPassword		# file only stores MD5 hashes, so search is for the hash, never the typed password

		USER_LINE=""		# reset, so a failed attempt never keeps an old match

		while read LINE
		do
			# grep finds the text anywhere on the line, so check the username and hash are in the correct columns
			LINE_DETAILS=($LINE)		# bash splits the line on spaces into one array element per column

			if [ "${LINE_DETAILS[1]}" == "$USER_NAME" -a "${LINE_DETAILS[2]}" == "$MD5PWD" ] ;then		# logical AND
				USER_LINE="$LINE"
			fi
		done < <(grep "$USER_NAME" "$USERS_FILE" | grep "$MD5PWD")		# first grep narrows down to the username, second to the hash

		USER_DETAILS=($USER_LINE)		# split into array USER_DETAILS

		if [ ${#USER_DETAILS[@]} -eq 0 ] ;then		# number of elements, 0 = no match found
			echo "Username and password not recognised, please try again!"
			echo
		else
			# copy each column into the logged-in user variables (same order as the users file)
			FIRST_NAME=${USER_DETAILS[0]}
			LEVEL=${USER_DETAILS[3]}
			DOJO_POINTS=${USER_DETAILS[4]}
			DESK_NUM=${USER_DETAILS[5]}
			MAX_NUM=${USER_DETAILS[6]}
			TEACHER=${USER_DETAILS[7]}
			CLASS=${USER_DETAILS[8]}
		fi
	done

	PASSWORD=""		# typed password no longer needed, so not kept in memory
	echo "Login successful! Hello $FIRST_NAME!"
	read -n 1 -r -s -p "Press any key to continue..."		# -n 1 = read one key only, -r = no backslash escapes, -s = do not display it
}

#########################################################
# USERS FILE (shared by the pupil and teacher sections) #
#########################################################

function loadUsers()		# f. to load all users into the U_arrays
{
	local f u p l d dsk m tch cls		# one variable per column of the users file
	# empty all arrays first, so loading twice never duplicates users
	U_FIRST=()
	U_USER=()
	U_PASS=()
	U_LEVEL=()
	U_DOJO=()
	U_DESK=()
	U_MAX=()
	U_TEACHER=()
	U_CLASS=()
	NUM_USERS=0

	while read -r f u p l d dsk m tch cls || [ -n "$f" ]		# read splits each line on spaces, one word per variable. Makes sure the last line is read even without a newline at the end
	do
		if [ -n "$f" ] ;then		# skip blank lines
			# NUM_USERS is the current row, so every column of one user shares the same index
			U_FIRST[$NUM_USERS]=$f
			U_USER[$NUM_USERS]=$u
			U_PASS[$NUM_USERS]=$p
			U_LEVEL[$NUM_USERS]=$l
			U_DOJO[$NUM_USERS]=$d
			U_DESK[$NUM_USERS]=$dsk
			U_MAX[$NUM_USERS]=$m
			U_TEACHER[$NUM_USERS]=$tch
			U_CLASS[$NUM_USERS]=$cls
			NUM_USERS=$((NUM_USERS + 1))		# arithmetic expansion used
		fi
	done < "$USERS_FILE"		# redirect users file into the while loop, one line per read
}

function saveUsers()		# f. to save the U_ arrays back to the users file
{
	local i

	>"$USERS_FILE"		# clear the contents of the file

	for ((i=0; i<NUM_USERS; i++))		# C++ style loop
	do
		if [ -n "${U_USER[$i]}" ] ;then		# removed users have an empty username and are not written back
			echo "${U_FIRST[$i]} ${U_USER[$i]} ${U_PASS[$i]} ${U_LEVEL[$i]} ${U_DOJO[$i]} ${U_DESK[$i]} ${U_MAX[$i]} ${U_TEACHER[$i]} ${U_CLASS[$i]}" >> "$USERS_FILE"		# appends one line per user
		fi
	done
}

function findUser()		# f. for searching users (index stored in FOUND)
{
	local i
	FOUND=-1		# -1 = not found, like returning -1 from a search in C++

	for ((i=0; i<NUM_USERS; i++))		# linearly search through all users
	do
		if [ "${U_USER[$i]}" == "$1" ] ;then		# usernames are unique, so one match at most
			FOUND=$i
		fi
	done
}

#########
# MENUS #
#########

function teacherMenu()
{
	clear
	echo "TEACHER SECTION - logged in as $FIRST_NAME"
	echo
	echo "Please choose from the options below"
	echo "1. Manage users"
	echo "2. View student quiz attempts"
	echo "3. View class statistics"
	echo "4. View student statistics"
	echo "5. Give feedback on this program"
	echo "6. Exit"
	readNumber 1 6		# only accept a valid menu option
	CHOICE=$NUMBER		# main reads CHOICE to call the matching function
}

function pupilMenu()
{
	clear
	echo "Hi $FIRST_NAME! You have $DOJO_POINTS DojoPoints!"
	echo
	echo "What would you like to do?"
	echo "1. Learn your 12 times tables"
	echo "2. Take the Tables Quiz"
	echo "3. Quit the programme"
	readNumber 1 3		# only accept a valid menu option
	CHOICE=$NUMBER
}

function getOpSymbol()		# f. for arithmetic operator symbols (symbol stored in OP_SYMBOL)
{
	case $1 in		# works like a switch statement from C++, ;; will act as the break
		1)
			OP_SYMBOL="+" ;;
		2)
			OP_SYMBOL="-" ;;
		3)
			OP_SYMBOL="x" ;;		# x instead of *, as * was expanded to file names by the shell in testing!
		4)
			OP_SYMBOL="/" ;;
	esac
}

#################
# PUPIL SECTION #
#################

function chooseTableNum()
{
	echo "Which number would you like to practise? (1 to $MAX_NUM)"		# MAX_NUM is set by the teacher for each pupil
	readNumber 1 $MAX_NUM
	TABLE_NUM=$NUMBER
}

function chooseArithOp()
{
	echo "Which tables would you like to do?"
	echo "1. Addition (+)"
	echo "2. Subtraction (-)"
	echo "3. Multiplication (x)"
	echo "4. Division (/)"
	readNumber 1 4
	ARITH_OP=$NUMBER
}

function learnTables()
{
	local count start=0 question answer		# start = first row of the table, 0 for all tables except division
	clear

	chooseTableNum
	chooseArithOp
	getOpSymbol $ARITH_OP		# symbol used in the finished message at the end

	case $ARITH_OP in		# display heading of the chosen table
		1)
			echo "ADDITION TABLES" ;;
		2)
			echo "SUBTRACTION TABLES" ;;
		3)
			echo "MULTIPLICATION TABLES" ;;
		4)
			echo "DIVISION TABLES"
			start=1 ;;		# division starts at number / number, never divide by 0!
	esac

	for ((count=start; count<=12; count++))		# one question per row of the table, up to 12
	do
		# only the question and answer change between the four tables, so the hint loop below is only written once
		case $ARITH_OP in
			1)
				question="$TABLE_NUM + $count"
				answer=$((TABLE_NUM + count)) ;;
			2)
				question="$((TABLE_NUM + count)) - $TABLE_NUM"		# starts at number - number = 0
				answer=$count ;;
			3)
				question="$TABLE_NUM x $count"
				answer=$((TABLE_NUM * count)) ;;
			4)
				question="$((TABLE_NUM * count)) / $TABLE_NUM"		# multiples of the number, so the answer is always a whole number
				answer=$count ;;
		esac

		echo "What is $question?"
		readNumber 0 999

		until [ $NUMBER -eq $answer ]		# learning mode, pupil keeps trying until correct
		do
			if [ $NUMBER -gt $answer ] ;then		# -gt = greater than
				echo "Not quite! Hint: it's lower!"
			else
				echo "Not quite! Hint: it's higher!"
			fi

			readNumber 0 999		# ask again for another answer
		done

		echo "Correct, well done!"
		echo
	done

	echo "Congratulations, you've finished the $TABLE_NUM $OP_SYMBOL tables!"
	read -n 1 -r -s -p "Press any key to continue..."
}

function showResults()		# f. to display results of each question and the score to the pupil
{
	local i mark
	echo "YOUR RESULTS"

	for ((i=0; i<NUM_QUESTIONS; i++))
	do
		if [ "${QUIZ_RESULTS[$i,1]}" -eq 0 ] ;then		# operator 0 = unanswered row (quiz ended early) so stop here
			break
		fi

		getOpSymbol ${QUIZ_RESULTS[$i,1]}		# column 1 stores the operator number, convert it into its symbol

		if [ ${QUIZ_RESULTS[$i,5]} -eq 1 ] ;then		# column 5 = 1 if the answer was correct
			mark="Correct!"
		else
			mark="Not quite"
		fi

		echo -e "Q$((i + 1)). ${QUIZ_RESULTS[$i,0]} $OP_SYMBOL ${QUIZ_RESULTS[$i,2]} = ${QUIZ_RESULTS[$i,3]}\tYou said: ${QUIZ_RESULTS[$i,4]}\t$mark"		# i + 1 as questions are numbered from 1
	done

	echo
	echo "You got $TOTAL_CORRECT out of $NUM_QUESTIONS correct!"
}

function write_to_file()		# f. for writing the 2D quiz results array to a separate attempt file
{
	local i mark
	local stamp=$(date +%Y%m%d%H%M%S)		# YYYYMMDDHHMMSS, so the newest attempts sort to the top
	local file="$RESULTS_DIR/${FIRST_NAME}-${stamp}-$((RANDOM % 999 + 1)).txt"		# random 1-999 to keep two potential pupils with the same name apart

	if [ ! -d "$RESULTS_DIR" ] ;then		# check if results folder exists
		mkdir "$RESULTS_DIR"		# if not, create it now
	fi

	if [ ! -f "$file" ] ;then		# check if the file exists
		touch "$file"		# if file does not exist, create it now empty
	fi

	>"$file"		# clear the contents of the file

	echo "Pupil: $FIRST_NAME    Date: $(date '+%d/%m/%Y %H:%M:%S')" >> "$file"		# first line: pupil name and date of the attempt

	for ((i=0; i<NUM_QUESTIONS; i++))		# rows = questions
	do
		if [ "${QUIZ_RESULTS[$i,1]}" -eq 0 ] ;then		# operator 0 = unanswered row, stop here
			break
		fi

		getOpSymbol ${QUIZ_RESULTS[$i,1]}

		if [ ${QUIZ_RESULTS[$i,5]} -eq 1 ] ;then
			mark="Correct"
		else
			mark="Wrong"
		fi

		# columns = num1, op, num2, actual answer, user answer, correct
		echo -e "Q$((i + 1)). ${QUIZ_RESULTS[$i,0]} $OP_SYMBOL ${QUIZ_RESULTS[$i,2]} = ${QUIZ_RESULTS[$i,3]}\tPupil's answer: ${QUIZ_RESULTS[$i,4]}\t$mark" >> "$file"		# appends one line per question
	done

	echo "You achieved a grade of $TOTAL_CORRECT/$NUM_QUESTIONS." >> "$file"		# last line, read back by the teacher statistics
}

function awardDojoPoints()		# f. to award DojoPoints for this attempt and save them to the users file
{
	local points=0		# below 10 correct awards no points

	if [ $TOTAL_CORRECT -ge 18 ] ;then		# high range checked first so only one range matches
		points=3
	elif [ $TOTAL_CORRECT -ge 13 ] ;then
		points=2
	elif [ $TOTAL_CORRECT -ge 10 ] ;then
		points=1
	fi

	DOJO_POINTS=$((DOJO_POINTS + points))

	if [ $points -gt 0 ] ;then
		echo "Amazing! You've earnt $points DojoPoints. You now have $DOJO_POINTS!"

		# reload the file first, so changes made since login are not overwritten
		loadUsers
		findUser "$USER_NAME"

		if [ $FOUND -ne -1 ] ;then		# only save if the pupil is still in the users file
			U_DOJO[$FOUND]=$DOJO_POINTS
			saveUsers
		fi
	else
		echo "No DojoPoints this time, keep practising and you'll get them next time!"
	fi
}

function takeQuiz()
{
	local i j q
	clear

	# initialise quiz counters for this attempt
	QUESTION=1
	TOTAL_CORRECT=0
	LIVES=3
	CONSECUTIVE_CORRECT=0
	CONSECUTIVE_WRONG=0
	echo "TABLES QUIZ"
	echo "There are 20 questions and you have 3 lives. Type 999 at any time to stop."
	echo

	for ((i=0; i<NUM_QUESTIONS; i++))		# clear the results array before each attempt
	do
		for ((j=0; j<6; j++))
		do
			QUIZ_RESULTS[$i,$j]=0
		done
	done

	until [ $QUESTION -gt $NUM_QUESTIONS -o $LIVES -le 0 ]		# logical OR, stop after the last question or when no lives remain
	do
		ARITH_OP=$((RANDOM % 4 + 1))		# RANDOM is a built-in random number, % 4 + 1 gives 1 to 4
		NUM1=$((RANDOM % MAX_NUM + 1))		# MAX_NUM is the highest number the teacher allows for this pupil
		NUM2=$((RANDOM % MAX_NUM + 1))

		case $ARITH_OP in
			1)
				CORRECT_ANSWER=$((NUM1 + NUM2))
				echo "Q$QUESTION. What is $NUM1 plus $NUM2?" ;;

			2)
				if [ $NUM1 -lt $NUM2 ] ;then		# ensure subtraction does not go negative
					TEMP=$NUM1
					NUM1=$NUM2
					NUM2=$TEMP
				fi

				CORRECT_ANSWER=$((NUM1 - NUM2))
				echo "Q$QUESTION. What is $NUM1 take away $NUM2?" ;;

			3)
				CORRECT_ANSWER=$((NUM1 * NUM2))
				echo "Q$QUESTION. What is $NUM1 times $NUM2?" ;;

			4)
				NUM1=$((NUM1 * NUM2))		# generate divisible first operand
				CORRECT_ANSWER=$((NUM1 / NUM2))		# bash only does integer division, so this is always exact here
				echo "Q$QUESTION. What is $NUM1 divided by $NUM2?" ;;
		esac

		readNumber 0 999
		ANSWER=$NUMBER

		if [ $ANSWER -eq 999 ] ;then		# 999 ends the quiz early, not stored as an answer
			echo "You stopped the quiz. Well done for trying!"
			break		# stop quiz!
		fi

		CORRECT=$((ANSWER == CORRECT_ANSWER))		# 1 if correct, 0 if wrong

		# save the results of this question into the 2D array (column order from the brief)
		q=$((QUESTION - 1))		# questions start at 1, array rows start at 0
		QUIZ_RESULTS[$q,0]=$NUM1
		QUIZ_RESULTS[$q,1]=$ARITH_OP
		QUIZ_RESULTS[$q,2]=$NUM2
		QUIZ_RESULTS[$q,3]=$CORRECT_ANSWER
		QUIZ_RESULTS[$q,4]=$ANSWER
		QUIZ_RESULTS[$q,5]=$CORRECT

		if [ $CORRECT -eq 1 ] ;then
			echo "Correct!"

			TOTAL_CORRECT=$((TOTAL_CORRECT + 1))
			CONSECUTIVE_CORRECT=$((CONSECUTIVE_CORRECT + 1))
			CONSECUTIVE_WRONG=0		# reset wrong streak

			if [ $CONSECUTIVE_CORRECT -eq 2 ] ;then		# if two correct answers in a row
				if [ $LIVES -lt 3 ] ;then		# only award extra life if below maximum
					LIVES=$((LIVES + 1))
					echo "You've gained a life! Lives: $LIVES"
				fi

				CONSECUTIVE_CORRECT=0		# reset correct streak
			fi
		else
			echo "Not quite! The answer was $CORRECT_ANSWER"

			CONSECUTIVE_WRONG=$((CONSECUTIVE_WRONG + 1))
			CONSECUTIVE_CORRECT=0		# reset correct streak

			if [ $CONSECUTIVE_WRONG -eq 2 ] ;then		# if two wrong answers in a row
				LIVES=$((LIVES - 1))
				CONSECUTIVE_WRONG=0

				echo "You've lost a life! Lives: $LIVES"
			fi
		fi

		QUESTION=$((QUESTION + 1))		# move on to the next question
		echo
	done

	if [ $LIVES -le 0 ] ;then		# less than or equal
		echo "Oh no, no lives left! The quiz is over this time."
	fi

	echo
	showResults		# display quiz attempt to the pupil
	echo
	awardDojoPoints

	if [ "${QUIZ_RESULTS[0,1]}" -ne 0 ] ;then		# operator 0 in the first row = no questions answered, so no attempt to save. Fixes empty attempt files from testing
		write_to_file		# save quiz attempt to text file for the teacher
	fi

	echo
	read -n 1 -r -s -p "Press any key to continue..."
}

###################
# TEACHER SECTION #
###################

function listClass()		# f. to number and display the logged-in teacher's pupils (indexes stored in CLASS_LIST)
{
	local i n=0		# n counts the pupils found, used for the menu numbers
	CLASS_LIST=()

	for ((i=0; i<NUM_USERS; i++))
	do
		if [ "${U_LEVEL[$i]}" == "2" -a "${U_TEACHER[$i]}" == "$USER_NAME" ] ;then		# pupils only, and only those of this teacher
			CLASS_LIST[$n]=$i		# store where this pupil is in the U_ arrays
			n=$((n + 1))
			echo "$n. ${U_FIRST[$i]} (${U_USER[$i]})"
		fi
	done
}

function choosePupil()		# f. for the teacher to choose one of their pupils (array index stored in PUPIL, -1 = go back)
{
	PUPIL=-1
	loadUsers		# always use the latest version of the users file
	listClass

	if [ ${#CLASS_LIST[@]} -eq 0 ] ;then
		echo "There are no pupils assigned to you yet."
		return		# leave function early, PUPIL stays -1
	fi

	echo "Choose a pupil by number (0 to go back):"
	readNumber 0 ${#CLASS_LIST[@]}		# number of pupils listed is the highest valid choice

	if [ $NUMBER -ne 0 ] ;then
		PUPIL=${CLASS_LIST[$((NUMBER - 1))]}		# menu starts at 1, array starts at 0
	fi
}

function viewAllUsers()		# password hashes never displayed
{
	local i role

	loadUsers
	# %-12s = display text left-aligned in a 12 character wide column, so the table lines up
	printf "%-12s%-12s%-9s%-7s%-6s%-5s%-6s%s\n" "NAME" "USERNAME" "ROLE" "CLASS" "DESK" "MAX" "DOJO" "TEACHER"

	for ((i=0; i<NUM_USERS; i++))
	do
		if [ "${U_LEVEL[$i]}" == "1" ] ;then		# convert level number into a readable role
			role="Teacher"
		else
			role="Pupil"
		fi

		printf "%-12s%-12s%-9s%-7s%-6s%-5s%-6s%s\n" "${U_FIRST[$i]}" "${U_USER[$i]}" "$role" "${U_CLASS[$i]}" "${U_DESK[$i]}" "${U_MAX[$i]}" "${U_DOJO[$i]}" "${U_TEACHER[$i]}"		# same widths as the heading row
	done
}

function readNewUserName()		# f. to ask for a username not taken yet (result stored in LETTERS)
{
	FOUND=0		# anything but -1, so the loop runs at least once

	until [ $FOUND -eq -1 ]		# -1 from findUser = username is free
	do
		readLetters "Enter the new username (letters only): "
		findUser "$LETTERS"

		if [ $FOUND -ne -1 ] ;then
			echo "That username is already taken, please choose another."
		fi
	done
}

function addPupil()		# new pupil is assigned to the logged-in teacher
{
	local i

	loadUsers
	i=$NUM_USERS		# new pupil goes in the next free row

	readLetters "Enter the pupil's first name: "
	U_FIRST[$i]=$LETTERS
	readNewUserName
	U_USER[$i]=$LETTERS
	readPassword new		# enforce the max 8 character rule
	hashPassword
	U_PASS[$i]=$MD5PWD		# only the hash is stored, never the typed password
	U_LEVEL[$i]=2		# level 2 = pupil
	U_DOJO[$i]=0		# new pupils start with no DojoPoints

	echo "Enter the pupil's desk (table) number in the classroom (1-$MAX_DESKS):"
	readNumber 1 $MAX_DESKS
	U_DESK[$i]=$NUMBER

	echo "Enter the highest table number this pupil may be asked (1-12):"
	readNumber 1 12
	U_MAX[$i]=$NUMBER

	U_TEACHER[$i]=$USER_NAME		# logged-in teacher becomes this pupil's teacher

	echo "Enter the pupil's class (2-6):"
	readNumber 2 6
	U_CLASS[$i]=$NUMBER

	NUM_USERS=$((NUM_USERS + 1))		# count the new row, otherwise saveUsers would not write it
	saveUsers
	echo "Pupil ${U_FIRST[$i]} has been added."
}

function addTeacher()		# columns not used by a teacher are stored as 0
{
	local i

	loadUsers
	i=$NUM_USERS		# new teacher goes in the next free row

	readLetters "Enter the teacher's first name: "
	U_FIRST[$i]=$LETTERS
	readNewUserName
	U_USER[$i]=$LETTERS
	readPassword new
	hashPassword
	U_PASS[$i]=$MD5PWD
	U_LEVEL[$i]=1		# level 1 = teacher
	# 0 keeps every column filled, so the users file still has 9 words on each line
	U_DOJO[$i]=0
	U_DESK[$i]=0
	U_MAX[$i]=0
	U_TEACHER[$i]=0
	U_CLASS[$i]=0

	NUM_USERS=$((NUM_USERS + 1))
	saveUsers
	echo "Teacher ${U_FIRST[$i]} has been added."
}

function editPupil()
{
	local editChoice

	choosePupil

	if [ $PUPIL -eq -1 ] ;then		# teacher chose to go back, or has no pupils
		return
	fi

	echo
	echo "Editing ${U_FIRST[$PUPIL]} (${U_USER[$PUPIL]})"
	echo "1. First name (currently ${U_FIRST[$PUPIL]})"
	echo "2. Password"
	echo "3. Desk number (currently ${U_DESK[$PUPIL]})"
	echo "4. Highest table number (currently ${U_MAX[$PUPIL]})"
	echo "5. Class (currently ${U_CLASS[$PUPIL]})"
	echo "6. DojoPoints (currently ${U_DOJO[$PUPIL]})"
	echo "7. Cancel"
	readNumber 1 7
	editChoice=$NUMBER

	case $editChoice in		# change only the chosen column in the U_ arrays
		1)
			# quiz attempt files are named by first name, so older attempts stay under the old name
			readLetters "Enter the new first name: "
			U_FIRST[$PUPIL]=$LETTERS ;;
		2)
			readPassword new
			hashPassword
			U_PASS[$PUPIL]=$MD5PWD ;;
		3)
			echo "Enter the new desk number (1-$MAX_DESKS):"
			readNumber 1 $MAX_DESKS
			U_DESK[$PUPIL]=$NUMBER ;;
		4)
			echo "Enter the new highest table number (1-12):"
			readNumber 1 12
			U_MAX[$PUPIL]=$NUMBER ;;
		5)
			echo "Enter the new class (2-6):"
			readNumber 2 6
			U_CLASS[$PUPIL]=$NUMBER ;;
		6)
			echo "Enter the new DojoPoints total (0-999):"
			readNumber 0 999
			U_DOJO[$PUPIL]=$NUMBER ;;
		7)
			echo "No changes made."
			return ;;		# cancel, leave before saveUsers
	esac

	saveUsers		# write the change back to users file
	echo "Pupil details updated."
}

function removePupil()
{
	local confirm

	choosePupil

	if [ $PUPIL -eq -1 ] ;then
		return
	fi

	read -p "Are you sure you want to remove ${U_FIRST[$PUPIL]} (${U_USER[$PUPIL]})? (y/n): " confirm		# -p displays the prompt on the same line

	if [ "$confirm" == "y" -o "$confirm" == "Y" ] ;then		# accept upper or lower case y, anything else cancels
		U_USER[$PUPIL]=""		# saveUsers skips users with an empty username
		saveUsers
		echo "Pupil removed. Their quiz attempt files are kept for the school's records."
	else
		echo "No changes made."
	fi
}

function manageUsers()
{
	while :		# repeat until the teacher goes back
	do
		clear
		echo "MANAGE USERS"
		echo "1. View all users"
		echo "2. Add pupil"
		echo "3. Edit pupil"
		echo "4. Remove pupil"
		echo "5. Add teacher"
		echo "6. Back to the main menu"
		readNumber 1 6

		case $NUMBER in		# NUMBER used directly from readNumber, no CHOICE needed for a sub menu
			1)
				viewAllUsers ;;
			2)
				echo "Register a new pupil"
				addPupil ;;
			3)
				echo "Edit existing pupil"
				editPupil ;;
			4)
				echo "Remove existing pupil"
				removePupil ;;
			5)
				echo "Register a new teacher"
				addTeacher ;;
			6)
				return ;;		# back to teacher menu, exit would end the whole programme!
		esac

		echo
		read -n 1 -r -s -p "Press any key to continue..."		# pause so the teacher can read the output before the screen clears
	done
}

function findAttempts()		# f. for creating a list of attempts of each student (stored in MATCHES, newest first)
{
	MATCHES=()		# empty, so a pupil with no attempts gives 0 matches

	if [ -d "$RESULTS_DIR" ] ;then		# folder exists, only created after the first quiz
		# timestamp in the file name means a reverse sort puts the newest attempt first
		MATCHES=($(find ./"$RESULTS_DIR" -name "$1-*.txt" | sort -r))		# run the commands, turn each file path into an array element
	fi
}

function getScore()		# f. for obtaining score from attempt file (stored in SCORE)
{
	SCORE="$(tail -n 1 "$1" | cut -d ' ' -f 6 | cut -d '/' -f 1)"		# only the last line of the file
}

function viewQuizAttempts()		# f. for viewing quiz attempts of each student
{
	local k name
	clear

	echo "VIEW STUDENT QUIZ ATTEMPTS"
	choosePupil

	if [ $PUPIL -ne -1 ] ;then		# -ne = not equal, -1 means the teacher went back
		name=${U_FIRST[$PUPIL]}		# case sensitive, name taken exactly as it is in the users file
		findAttempts "$name"

		if [ ${#MATCHES[@]} -eq 0 ] ;then
			echo "$name has not attempted a quiz yet."
		else
			echo
			echo "Quiz attempts for $name (latest first):"

			for ((k=0; k<${#MATCHES[@]}; k++))		# list all attempts as a numbered menu
			do
				echo "$((k + 1)). ${MATCHES[$k]#./$RESULTS_DIR/}"		# remove folder path, display only the file name
			done

			echo "Choose an attempt to view (0 to go back):"
			readNumber 0 ${#MATCHES[@]}

			if [ $NUMBER -ne 0 ] ;then
				echo
				cat "${MATCHES[$((NUMBER - 1))]}"		# cat displays the whole attempt file on screen
			fi
		fi
	fi

	echo
	read -n 1 -r -s -p "Press any key to continue..."
}

function viewStudentStats()		# f. for viewing individual student statistics
{
	local k name total=0 best=0		# total for the average, also for the highest score
	clear

	echo "VIEW STUDENT STATISTICS"
	choosePupil

	if [ $PUPIL -ne -1 ] ;then
		name=${U_FIRST[$PUPIL]}
		findAttempts "$name"

		echo
		echo "$name - class ${U_CLASS[$PUPIL]}, desk ${U_DESK[$PUPIL]}, highest table ${U_MAX[$PUPIL]}, ${U_DOJO[$PUPIL]} DojoPoints"

		if [ ${#MATCHES[@]} -eq 0 ] ;then
			echo "$name has not attempted a quiz yet."
		else
			for ((k=0; k<${#MATCHES[@]}; k++))		# loop through all attempt files of this pupil
			do
				getScore "${MATCHES[$k]}"
				echo "${MATCHES[$k]#./$RESULTS_DIR/}: $SCORE/20"
				total=$((total + SCORE))

				if [ $SCORE -gt $best ] ;then		# update highest score
					best=$SCORE
				fi
			done

			echo
			echo "Attempts: ${#MATCHES[@]}"
			echo "Best score: $best/20"
			echo "Average score: $((total / ${#MATCHES[@]}))/20"		# integer average
		fi
	fi

	echo
	read -n 1 -r -s -p "Press any key to continue..."
}

function viewClassStats()		# f. for viewing overall class statistics
{
	local i k d pupils=0 bestPupil=-1 bestDesk=0 attempts=0 total=0		# -1 and 0 = nothing chosen yet
	local DESK_TOTAL=()		# total DojoPoints per desk, desk number is the index
	clear

	echo "VIEW CLASS STATISTICS"
	loadUsers

	for ((d=1; d<=MAX_DESKS; d++))		# all desks start at 0 DojoPoints
	do
		DESK_TOTAL[$d]=0
	done

	for ((i=0; i<NUM_USERS; i++))		# one pass through the users collects all statistics
	do
		if [ "${U_LEVEL[$i]}" == "2" -a "${U_TEACHER[$i]}" == "$USER_NAME" ] ;then		# pupils of this teacher only
			pupils=$((pupils + 1))

			if [ $bestPupil -eq -1 ] || [ ${U_DOJO[$i]} -gt ${U_DOJO[$bestPupil]} ] ;then		# first pupil found, or more points than the best so far
				bestPupil=$i
			fi

			d=${U_DESK[$i]}
			DESK_TOTAL[$d]=$((DESK_TOTAL[$d] + U_DOJO[$i]))		# add this pupil's points to their desk

			findAttempts "${U_FIRST[$i]}"

			for ((k=0; k<${#MATCHES[@]}; k++))		# add all attempt scores of this pupil to the class total
			do
				getScore "${MATCHES[$k]}"
				total=$((total + SCORE))
				attempts=$((attempts + 1))
			done
		fi
	done

	if [ $pupils -eq 0 ] ;then
		echo "There are no pupils assigned to you yet."
	else
		for ((d=1; d<=MAX_DESKS; d++))		# find the desk with the highest DojoPoints total
		do
			if [ $bestDesk -eq 0 ] || [ ${DESK_TOTAL[$d]} -gt ${DESK_TOTAL[$bestDesk]} ] ;then		# on a tie the lower desk number is kept
				bestDesk=$d
			fi
		done

		echo "Pupils in your class: $pupils"
		echo "Highest DojoPoints: ${U_FIRST[$bestPupil]} with ${U_DOJO[$bestPupil]}"
		echo "Desk with the most DojoPoints: desk $bestDesk with ${DESK_TOTAL[$bestDesk]}"

		if [ $attempts -eq 0 ] ;then		# avoid dividing by 0 in the average below
			echo "No quiz attempts yet."
		else
			echo "Quiz attempts in total: $attempts"
			echo "Class average score: $((total / attempts))/20"		# integer average
		fi
	fi

	echo
	read -n 1 -r -s -p "Press any key to continue..."
}

function giveFeedback()		# f. for teachers to give feedback to dev, for improvement of future version of the programme
{
	local feedback
	clear

	echo "GIVE FEEDBACK"
	read -p "Type your feedback and press Enter: " feedback		# whole line is kept, spaces included

	if [ -n "$feedback" ] ;then		# a blank Enter saves nothing
		echo "$(date '+%d/%m/%Y %H:%M') $USER_NAME: $feedback" >> "$FEEDBACK_FILE"		# appends, so earlier feedback is never lost
		echo "Thank you, your feedback has been saved."
	fi

	echo
	read -n 1 -r -s -p "Press any key to continue..."
}

########
# MAIN #
########

function main()		# there is no built-in main function in bash! (written this way because we're used to C/C++)
{
	while :		# infinite loop
	do
		if [ $LEVEL -eq 1 ] ;then		# level 1 = teacher
			teacherMenu		# f. call

			case $CHOICE in
				1)
					manageUsers ;;		# f. call
				2)
					viewQuizAttempts ;;		# f. call
				3)
					viewClassStats ;;		# f. call
				4)
					viewStudentStats ;;		# f. call
				5)
					giveFeedback ;;		# f. call
				6)
					clear
					echo "Goodbye $FIRST_NAME, thank you for using the Table Learning System."
					exit ;;		# end programme, only way out of the infinite loop!
			esac

		elif [ $LEVEL -eq 2 ] ;then		# level 2 = pupil
			pupilMenu

			case $CHOICE in
				1)
					learnTables ;;
				2)
					takeQuiz ;;
				3)
					clear		# clear first, so the thank you message will stays on screen
					echo "Thanks for practising, $FIRST_NAME! See you next time!"
					exit ;;
			esac

		else
			echo "Invalid user level!"		# if the users file holds a level that is not 1 or 2
			exit 1
		fi
	done		# end of infinite loop
}

login		# function call, runs first and sets LEVEL from the users file
main		# function call, runs second