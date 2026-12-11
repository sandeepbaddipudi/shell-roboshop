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

# Install Maven
dnf install maven -y &>> "$LOGS_FILE"
VALIDATE $? "Installing Maven"

# Create system user
id roboshop &>> "$LOGS_FILE"

if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin \
    --comment "roboshop system shipping" roboshop &>> "$LOGS_FILE"

    VALIDATE $? "Creating system shipping user"
else
    echo -e "Roboshop shipping already exists .. $Y SKIPPING $N"
fi

# Create application directory
mkdir -p /app
VALIDATE $? "Creating Directory"

# Download application
curl -f -L -o /tmp/shipping.zip \
https://roboshop-artifacts.s3.amazonaws.com/shipping-v3.zip &>> "$LOGS_FILE"

VALIDATE $? "Downloading shipping code"

# Extract application
cd /app
VALIDATE $? "Moving to app directory"

rm -rf /app/*
VALIDATE $? "Removing existing code"

unzip -o /tmp/shipping.zip -d /app &>> "$LOGS_FILE"
VALIDATE $? "Unzipping shipping code"

# Build application
cd /app
mvn clean package &>> "$LOGS_FILE"
VALIDATE $? "Installing and building shipping"

# Rename JAR
mv target/shipping-1.0.jar /app/shipping.jar &>> "$LOGS_FILE"
VALIDATE $? "Moving and renaming shipping"

# Verify service file exists
if [ ! -f "$SCRIPT_DIR/shipping.service" ]; then
    echo "shipping.service not found in $SCRIPT_DIR" | tee -a "$LOGS_FILE"
    exit 1
fi

# Remove old mask
systemctl unmask shipping &>> "$LOGS_FILE"
VALIDATE $? "Unmasking shipping service"

# Copy service file
cp "$SCRIPT_DIR/shipping.service" /etc/systemd/system/shipping.service &>> "$LOGS_FILE"
VALIDATE $? "Copying shipping service"

# Verify copied file
if [ ! -f /etc/systemd/system/shipping.service ]; then
    echo "Shipping service file not found in systemd directory"
    exit 1
fi

# Install MySQL
dnf install mysql -y &>> "$LOGS_FILE"
VALIDATE $? "Installing MySQL"

mysql -h $MYSQL_HOST -uroot -pRoboShop@1 -e 'use cities' &>> "$LOGS_FILE"

if[ $? -ne 0 ]; then
    # Load database
    mysql -h "$MYSQL_HOST" -uroot -p'RoboShop@1' < /app/db/schema.sql &>> "$LOGS_FILE"
    VALIDATE $? "Loading schema"

    mysql -h "$MYSQL_HOST" -uroot -p'RoboShop@1' < /app/db/app-user.sql &>> "$LOGS_FILE"
    VALIDATE $? "Loading app user"

    mysql -h "$MYSQL_HOST" -uroot -p'RoboShop@1' < /app/db/master-data.sql &>> "$LOGS_FILE"
    VALIDATE $? "Loading master data"
else
    echo -e "data is already loaded ... $Y SKIPPING $N"

fi



# Reload systemd
systemctl daemon-reload &>> "$LOGS_FILE"
VALIDATE $? "Reloading systemd"

# Enable service
systemctl enable shipping &>> "$LOGS_FILE"
VALIDATE $? "Enabling shipping"

# Start service
systemctl start shipping &>> "$LOGS_FILE"
VALIDATE $? "Starting shipping"

echo -e "$G Shipping setup completed successfully $N"
