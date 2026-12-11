#!/bin/bash

USERID=$(id -u)

LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/payment.log"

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

# Install Maven
dnf install python3 gcc python3-devel -y &>> "$LOGS_FILE"
VALIDATE $? "Installing python"

# Create system user
id roboshop &>> "$LOGS_FILE"

if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin \
    --comment "roboshop system payment" roboshop &>> "$LOGS_FILE"

    VALIDATE $? "Creating system payment user"
else
    echo -e "Roboshop payment already exists .. $Y SKIPPING $N"
fi

# Create application directory
mkdir -p /app
VALIDATE $? "Creating Directory"

# Download application
curl -f -L -o /tmp/payment.zip \
https://roboshop-artifacts.s3.amazonaws.com/payment-v3.zip &>> "$LOGS_FILE"

VALIDATE $? "Downloading payment code"

# Extract application
cd /app
VALIDATE $? "Moving to app directory"

rm -rf /app/*
VALIDATE $? "Removing existing code"

unzip -o /tmp/payment.zip -d /app &>> "$LOGS_FILE"
VALIDATE $? "Unzipping payment code"

cd /app 
pip3 install -r requirements.txt
VALIDATE $? "Installing dependencies"

# Copy service file
cp "$SCRIPT_DIR/payment.service" /etc/systemd/system/payment.service &>> "$LOGS_FILE"
VALIDATE $? "Copying payment service"

# Reload systemd
systemctl daemon-reload &>> "$LOGS_FILE"
VALIDATE $? "Reloading systemd"

# Enable service
systemctl enable payment &>> "$LOGS_FILE"
VALIDATE $? "Enabling payment"

# Start service
systemctl start payment &>> "$LOGS_FILE"
VALIDATE $? "Starting payment"

echo -e "$G payment setup completed successfully $N"