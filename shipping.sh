#!/bin/bash

USERID=$(id -u)
LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/$0.log"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"
SCRIPT_DIR=$PWD
MYSQL_HOST=mysql.sandeepbaddipudi.online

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

dnf install maven -y &>>$LOGS_FILE
VALIDATE $? "Installing maven"

id roboshop &>>$LOGS_FILE
if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin --comment "roboshop system shipping" roboshop  &>>$LOGS_FILE
    VALIDATE $? "Creating System shipping"
else
    echo -e "Roboshop shipping already exist .. $Y SKIPPING $N"
fi

mkdir -p /app 
VALIDATE $? "Creating Directory"

curl -o /tmp/shipping.zip https://roboshop-artifacts.s3.amazonaws.com/shipping-v3.zip 
VALIDATE $? "Downloading catelogue code"

cd /app
VALIDATE $? "Moving to app directory" 

rm -rf /app/*
VALIDATE $? "Removing the exisitng code"

unzip /tmp/shipping.zip
VALIDATE $? "Unzip shipping code" 

cd /app 
mvn clean package 
VALIDATE $? "Installing and building shipping"

mv target/shipping-1.0.jar shipping.jar  &>>$LOGS_FILE
VALIDATE $? "Moving and Renaming shipping" &>>$LOGS_FILE

cp $SCRIPT_DIR/shipping.service /etc/systemd/system/shipping.service &>>$LOGS_FILE
VALIDATE $? "Created systemctl service"

dnf install mysql -y &>>$LOGS_FILE
VALIDATE $? "Installing MySQl"


mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/schema.sql &>>$LOGS_FILE
mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/app-user.sql &>>$LOGS_FILE
mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/master-data.sql &>>$LOGS_FILE

systemctl unmask shipping &>>$LOGS_FILE
VALIDATE $? "Unmasking shipping service"

systemctl daemon-reload &>>$LOGS_FILE
VALIDATE $? "Reloading systemd"

systemctl enable shipping &>>$LOGS_FILE
VALIDATE $? "Enabling shipping"

systemctl start shipping &>>$LOGS_FILE
VALIDATE $? "Starting shipping"