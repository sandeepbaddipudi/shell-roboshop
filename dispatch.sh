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

dnf install golang -y
VALIDATE $? "Installing golang"


# Create system user
id roboshop &>> "$LOGS_FILE"

if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin \
    --comment "roboshop system user" roboshop &>> "$LOGS_FILE"

    VALIDATE $? "Creating system user user"
else
    echo -e "Roboshop user already exists .. $Y SKIPPING $N"
fi


mkdir /app 


curl -L -o /tmp/dispatch.zip https://roboshop-artifacts.s3.amazonaws.com/dispatch-v3.zip 
cd /app 
unzip /tmp/dispatch.zip
VALIDATE $? "Downloaded and unzipped frontend"

cd /app 
go mod init dispatch
go get 
go build

cp "$SCRIPT_DIR/dispatch.service" etc/systemd/system/dispatch.service &>> "$LOGS_FILE"
VALIDATE $? "Copying dispatch service"

systemctl daemon-reload
VALIDATE $? "Reloading systemd"

systemctl enable dispatch 
VALIDATE $? "Enabling dispatch"

systemctl start dispatch
VALIDATE $? "start dispatch"
