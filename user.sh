#!/bin/bash

USERID=$(id -u)
LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/$0.log"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"
SCRIPT_DIR=$PWD
MONGODB_HOST=mongodb.sandeepbaddipudi.online
if [ $USERID -ne 0 ]; then
    echo -e "$R Please run this script with root user access $N" | tee -a $LOGS_FILE
    exit 1
fi

mkdir -p $LOGS_FOLDER

VALIDATE(){
    if [ $1 -ne 0 ]; then
        echo -e "$2 ... $R FAILURE $N" | tee -a $LOGS_FILE
        exit 1
    else
        echo -e "$2 ... $G SUCCESS $N" | tee -a $LOGS_FILE
    fi
}

dnf module disable nodejs -y &>>$LOGS_FILE
VALIDATE $? "Disabling NodeJs Default version"

dnf module enable nodejs:20 -y &>>$LOGS_FILE
VALIDATE $? "Enabiling nodejs 20"

dnf install nodejs -y &>>$LOGS_FILE
VALIDATE $? "Install Nodejs"

id roboshop &>>$LOGS_FILE
if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin --comment "roboshop system user" roboshop  &>>$LOGS_FILE
    VALIDATE $? "Creating System User"
else
    echo -e "Roboshop user already exist .. $Y SKIPPING $N"
fi

mkdir -p /app 
VALIDATE $? "Creating Directory"

curl -o /tmp/user.zip https://roboshop-artifacts.s3.amazonaws.com/user-v3.zip 
VALIDATE $? "Downloading catelogue code"

cd /app
VALIDATE $? "Moving to app directory" 

rm -rf /app/*
VALIDATE $? "Removing the exisitng code"
unzip /tmp/user.zip
VALIDATE $? "Unzip user code" 

npm install
VALIDATE $? "installing npm dependencies" 


cp "$SCRIPT_DIR/user.service" /etc/systemd/system/user.service
VALIDATE $? "Copying user service file"

systemctl daemon-reload &>> "$LOGS_FILE"
VALIDATE $? "Reloading systemd"

systemctl enable user &>> "$LOGS_FILE"
VALIDATE $? "Enabling user"

systemctl start user &>> "$LOGS_FILE"
VALIDATE $? "Starting user"
