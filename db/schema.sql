IF DB_ID(N'PairUpDB') IS NULL
    EXEC(N'CREATE DATABASE PairUpDB');
GO

USE PairUpDB;
GO



CREATE TABLE Users
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Login NVARCHAR(50) COLLATE Latin1_General_100_CI_AS NOT NULL,
    PasswordHash VARBINARY(64) NOT NULL,
    PasswordSalt VARBINARY(32) NOT NULL,
    PasswordIterations INT NOT NULL DEFAULT 100000,
    Name NVARCHAR(100) NOT NULL,
    GroupName NVARCHAR(50) NOT NULL,
    TimeZoneId NVARCHAR(100) NOT NULL,

    CONSTRAINT UQ_Users_Login UNIQUE (Login),
    CONSTRAINT CK_Users_PasswordIterations
        CHECK (PasswordIterations > 0)
);
GO



CREATE TABLE Subjects
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,

    CONSTRAINT UQ_Subjects_Name UNIQUE (Name)
);
GO



CREATE TABLE Goals
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,

    CONSTRAINT UQ_Goals_Name UNIQUE (Name)
);
GO


CREATE TABLE UserSubjects
(
    UserId INT NOT NULL,
    SubjectId INT NOT NULL,

    CONSTRAINT PK_UserSubjects
        PRIMARY KEY (UserId, SubjectId),

    CONSTRAINT FK_UserSubjects_Users
        FOREIGN KEY (UserId) REFERENCES Users(Id),

    CONSTRAINT FK_UserSubjects_Subjects
        FOREIGN KEY (SubjectId) REFERENCES Subjects(Id)
);
GO



CREATE TABLE UserGoals
(
    UserId INT NOT NULL,
    GoalId INT NOT NULL,

    CONSTRAINT PK_UserGoals
        PRIMARY KEY (UserId, GoalId),

    CONSTRAINT FK_UserGoals_Users
        FOREIGN KEY (UserId) REFERENCES Users(Id),

    CONSTRAINT FK_UserGoals_Goals
        FOREIGN KEY (GoalId) REFERENCES Goals(Id)
);
GO


CREATE TABLE AvailabilitySlots
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL,
    DayOfWeek TINYINT NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,

    CONSTRAINT FK_AvailabilitySlots_Users
        FOREIGN KEY (UserId) REFERENCES Users(Id),

    CONSTRAINT CK_AvailabilitySlots_Day
        CHECK (DayOfWeek BETWEEN 0 AND 6),

    CONSTRAINT CK_AvailabilitySlots_Time
        CHECK (StartTime < EndTime)
);
GO

CREATE TABLE PartnerRequests
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    SenderId INT NOT NULL,
    ReceiverId INT NOT NULL,
    Status NVARCHAR(20) NOT NULL DEFAULT N'Pending',
    CreatedAtUtc DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAtUtc DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),

    PairUser1Id AS
        (CASE WHEN SenderId < ReceiverId
              THEN SenderId ELSE ReceiverId END) PERSISTED,

    PairUser2Id AS
        (CASE WHEN SenderId < ReceiverId
              THEN ReceiverId ELSE SenderId END) PERSISTED,

    CONSTRAINT FK_PartnerRequests_Sender
        FOREIGN KEY (SenderId) REFERENCES Users(Id),

    CONSTRAINT FK_PartnerRequests_Receiver
        FOREIGN KEY (ReceiverId) REFERENCES Users(Id),

    CONSTRAINT CK_PartnerRequests_DifferentUsers
        CHECK (SenderId <> ReceiverId),

    CONSTRAINT CK_PartnerRequests_Status
        CHECK (Status IN
            (N'Pending', N'Accepted', N'Rejected', N'Cancelled'))
);
GO


CREATE UNIQUE INDEX UX_PartnerRequests_ActivePair
ON PartnerRequests(PairUser1Id, PairUser2Id)
WHERE Status IN (N'Pending', N'Accepted');
GO

CREATE TABLE Chats
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PartnerRequestId INT NOT NULL,
    CreatedAtUtc DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_Chats_PartnerRequests
        FOREIGN KEY (PartnerRequestId)
        REFERENCES PartnerRequests(Id),

    CONSTRAINT UQ_Chats_PartnerRequest
        UNIQUE (PartnerRequestId)
);
GO

CREATE TABLE Messages
(
    Id INT IDENTITY(1,1) PRIMARY KEY,
    ChatId INT NOT NULL,
    SenderId INT NOT NULL,
    Content NVARCHAR(4000) NOT NULL,
    SentAtUtc DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    OperationId UNIQUEIDENTIFIER NOT NULL,

    CONSTRAINT FK_Messages_Chats
        FOREIGN KEY (ChatId) REFERENCES Chats(Id),

    CONSTRAINT FK_Messages_Users
        FOREIGN KEY (SenderId) REFERENCES Users(Id),

    CONSTRAINT UQ_Messages_Sender_Operation
        UNIQUE (SenderId, OperationId),

    CONSTRAINT CK_Messages_Content
        CHECK (LEN(Content) > 0)
);
GO


CREATE INDEX IX_AvailabilitySlots_UserId
ON AvailabilitySlots(UserId);

CREATE INDEX IX_PartnerRequests_Receiver_Status
ON PartnerRequests(ReceiverId, Status);

CREATE INDEX IX_Messages_ChatId_SentAt
ON Messages(ChatId, SentAtUtc);
GO

SELECT
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO
