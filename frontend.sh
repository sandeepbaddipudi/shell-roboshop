#!/bin/bash

USERID=$(id -u)

LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/shipping.log"

R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"

# Get the actual script directory
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

MYSQL_HOST="mysql.sandeepbaddipudi.online"

# Root access validation
if [ "$USERID" -ne 0 ]; then
    echo -e "$R Please run this script with root user access $N"
    exit 1
fi

mkdir -p "$LOGS_FOLDER"

VALIDATE() {
    if [ "$1" -ne 0 ]; then
        echo -e "$2 ... $R FAILURE $N" | tee -a "$LOGS_FILE"
        exit 1
    else
        echo -e "$2 ... $G SUCCESS $N" | tee -a "$LOGS_FILE"
    fi
}

dnf module disable nginx -y &>>$LOGS_FILE
dnf module enable nginx:1.24 -y &>>$LOGS_FILE
dnf install nginx -y &>>$LOGS_FILE
VALIDATE $? "Installing Nginx"

systemctl enable nginx &>>$LOGS_FILE
systemctl start nginx 
VALIDATE $? "ENABLED AND START NGINX"

rm -rf /usr/share/nginx/html/* 
VALIDATE $? "Remove the default content"

curl -o /tmp/frontend.zip https://roboshop-artifacts.s3.amazonaws.com/frontend-v3.zip
cd /usr/share/nginx/html 
unzip /tmp/frontend.zip
VALIDATE $? "Downloaded and unzipped frontend"

rm -rf /etc/nginx/nginx.conf

cp $SCRIPT_DIR/nginx.conf /etc/nginx/nginx.conf
VALIDATE $? "COPIED OUR NGINX CONF FILE"

systemctl restart nginx
VALIDATE $? "ReSTARTed NGINX"